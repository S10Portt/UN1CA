/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * Syncs the active persist.sys.pif.* profile for DroidGuard's native
 * property reads. Android 17+ bionic serves ro.appcompat_override.<name>
 * after Zygote enables appcompat overrides for com.google.android.gms.unstable
 * only; older releases keep the legacy /dev/__properties__/appcompat_override
 * folder that Zygote bind-mounts for the same process.
 */
#define _GNU_SOURCE
#include <android/log.h>
#include <ctype.h>
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <sched.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mount.h>
#include <sys/stat.h>
#include <sys/system_properties.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <sys/xattr.h>
#include <unistd.h>

#define PROP_DIR "/dev/__properties__"
#define OVERRIDE_DIR "/dev/__properties__/appcompat_override"
#define OVERRIDE_PROP_INFO "/dev/__properties__/appcompat_override/property_info"
#define APPLIED_KEYS_FILE "/dev/__properties__/.pif_applied_keys"
#define REZETPROP_BIN "/system/bin/rezetprop"
#define OVERRIDE_PREFIX "ro.appcompat_override."
#define OVERRIDE_ACTIVE_PROP "sys.pif.overrides"
#define MAX_OVERRIDES 256
#define MAX_NAME_LEN 128
#define MAX_VAL_LEN 256

struct prop_entry {
    char name[MAX_NAME_LEN];
    char value[MAX_VAL_LEN];
};

static const char *const PARTITIONS[] = {
    "", "system.", "system_ext.", "vendor.", "odm.", "product.",
    "bootimage.", "system_dlkm.", "vendor_dlkm.", "odm_dlkm.",
};

static void log_msg(const char *msg) {
    __android_log_print(ANDROID_LOG_INFO, "pif_prop_sync", "%s", msg);
    int fd = open("/dev/kmsg", O_WRONLY | O_CLOEXEC);
    if (fd >= 0) {
        dprintf(fd, "pif_prop_sync: %s\n", msg);
        close(fd);
    }
}

static bool read_clean_prop(const char *name, char *out, size_t out_sz) {
    char raw[PROP_VALUE_MAX + 1];
    int len = __system_property_get(name, raw);
    if (len <= 0) {
        out[0] = '\0';
        return false;
    }
    raw[len] = '\0';
    char *start = raw;
    while (*start && isspace((unsigned char)*start)) start++;
    char *end = start + strlen(start);
    while (end > start && isspace((unsigned char)end[-1])) *--end = '\0';
    if (*start == '\0' || strcmp(start, "null") == 0) {
        out[0] = '\0';
        return false;
    }
    snprintf(out, out_sz, "%s", start);
    return true;
}

static bool prop_exists(const char *name) {
    return __system_property_find(name) != NULL;
}

static int read_sdk_int(void) {
    char raw[PROP_VALUE_MAX + 1];
    int len = __system_property_get("ro.build.version.sdk", raw);
    if (len <= 0) return 0;
    raw[len] = '\0';
    return atoi(raw);
}

static void add_override(struct prop_entry *entries, size_t *count,
                         const char *name, const char *value) {
    if (!name || !value || !*value) return;
    if (*count >= MAX_OVERRIDES) return;
    if (!prop_exists(name)) return;
    for (size_t i = 0; i < *count; i++) {
        if (strcmp(entries[i].name, name) == 0) {
            snprintf(entries[i].value, MAX_VAL_LEN, "%s", value);
            return;
        }
    }
    snprintf(entries[*count].name, MAX_NAME_LEN, "%s", name);
    snprintf(entries[*count].value, MAX_VAL_LEN, "%s", value);
    (*count)++;
}

static bool parse_fingerprint(const char *fp,
                              char *brand, size_t brand_sz,
                              char *product, size_t product_sz,
                              char *device, size_t device_sz,
                              char *release, size_t release_sz,
                              char *build_id, size_t id_sz,
                              char *incremental, size_t inc_sz,
                              char *type, size_t type_sz,
                              char *tags, size_t tags_sz) {
    char copy[MAX_VAL_LEN];
    snprintf(copy, sizeof(copy), "%s", fp);
    char *c1 = strchr(copy, ':');
    if (!c1) return false;
    *c1++ = '\0';
    char *c2 = strchr(c1, ':');
    if (!c2) return false;
    *c2++ = '\0';

    char *p1 = strchr(copy, '/');
    char *p2 = p1 ? strchr(p1 + 1, '/') : NULL;
    if (!p1 || !p2) return false;
    *p1++ = '\0';
    *p2++ = '\0';

    char *m1 = strchr(c1, '/');
    char *m2 = m1 ? strchr(m1 + 1, '/') : NULL;
    if (!m1 || !m2) return false;
    *m1++ = '\0';
    *m2++ = '\0';

    char *e1 = strchr(c2, '/');
    if (!e1) return false;
    *e1++ = '\0';

    if (!brand[0]) snprintf(brand, brand_sz, "%s", copy);
    if (!product[0]) snprintf(product, product_sz, "%s", p1);
    if (!device[0]) snprintf(device, device_sz, "%s", p2);
    if (!release[0]) snprintf(release, release_sz, "%s", c1);
    if (!build_id[0]) snprintf(build_id, id_sz, "%s", m1);
    if (!incremental[0]) snprintf(incremental, inc_sz, "%s", m2);
    if (!type[0]) snprintf(type, type_sz, "%s", c2);
    if (!tags[0]) snprintf(tags, tags_sz, "%s", e1);
    return true;
}

static bool is_zero_block(const unsigned char *buf, size_t len) {
    for (size_t i = 0; i < len; i++) {
        if (buf[i] != 0) return false;
    }
    return true;
}

static bool set_fscreate_con(const char *con, ssize_t len) {
    int fd = open("/proc/thread-self/attr/fscreate", O_WRONLY | O_CLOEXEC);
    if (fd < 0) fd = open("/proc/self/attr/fscreate", O_WRONLY | O_CLOEXEC);
    if (fd < 0) return false;
    ssize_t w = (con && len > 0) ? write(fd, con, (size_t)len) : write(fd, "", 0);
    close(fd);
    return w >= 0;
}

static bool copy_sparse_with_context(const char *src_path, const char *dst_tmp,
                                     const char *dst_final) {
    struct stat st;
    if (lstat(src_path, &st) != 0 || !S_ISREG(st.st_mode)) return true;

    char con[256];
    ssize_t con_len = lgetxattr(src_path, "security.selinux", con, sizeof(con) - 1);
    if (con_len > 0) con[con_len] = '\0';

    int in_fd = open(src_path, O_RDONLY | O_CLOEXEC);
    if (in_fd < 0) return false;

    unlink(dst_tmp);
    if (con_len > 0) set_fscreate_con(con, con_len);
    int out_fd = open(dst_tmp, O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC, 0644);
    if (con_len > 0) set_fscreate_con(NULL, 0);
    if (out_fd < 0) {
        close(in_fd);
        return false;
    }

    unsigned char buf[4096];
    off_t offset = 0;
    bool ok = true;
    while (offset < st.st_size) {
        ssize_t n = read(in_fd, buf, sizeof(buf));
        if (n < 0) {
            if (errno == EINTR) continue;
            ok = false;
            break;
        }
        if (n == 0) break;
        if (!is_zero_block(buf, (size_t)n)) {
            if (pwrite(out_fd, buf, (size_t)n, offset) != n) {
                ok = false;
                break;
            }
        }
        offset += n;
    }

    if (ok && ftruncate(out_fd, st.st_size) != 0) ok = false;
    if (ok) {
        fchmod(out_fd, st.st_mode & 07777);
        fchown(out_fd, st.st_uid, st.st_gid);
        if (con_len > 0) {
            fsetxattr(out_fd, "security.selinux", con, (size_t)con_len, 0);
        }
    }

    close(in_fd);
    close(out_fd);

    if (!ok) {
        unlink(dst_tmp);
        return false;
    }
    if (rename(dst_tmp, dst_final) != 0) {
        unlink(dst_tmp);
        return false;
    }
    return true;
}

static bool clone_property_dir(void) {
    static const char prop_dev_con[] = "u:object_r:properties_device:s0";
    set_fscreate_con(prop_dev_con, sizeof(prop_dev_con));
    int mk = mkdir(OVERRIDE_DIR, 0711);
    int mk_err = errno;
    set_fscreate_con(NULL, 0);
    if (mk != 0 && mk_err != EEXIST) {
        log_msg("mkdir appcompat_override failed");
        return false;
    }
    chmod(OVERRIDE_DIR, 0711);
    chown(OVERRIDE_DIR, 0, 0);
    lsetxattr(OVERRIDE_DIR, "security.selinux", prop_dev_con, sizeof(prop_dev_con), 0);

    DIR *dir = opendir(PROP_DIR);
    if (!dir) {
        log_msg("opendir /dev/__properties__ failed");
        return false;
    }

    struct dirent *de;
    bool ok = true;
    while ((de = readdir(dir)) != NULL) {
        if (de->d_name[0] == '.') continue;
        if (strcmp(de->d_name, "appcompat_override") == 0) continue;
        if (strcmp(de->d_name, "property_info") == 0) continue;

        char src[PATH_MAX], tmp[PATH_MAX], dst[PATH_MAX];
        snprintf(src, sizeof(src), "%s/%s", PROP_DIR, de->d_name);
        snprintf(tmp, sizeof(tmp), "%s/.%s.tmp", OVERRIDE_DIR, de->d_name);
        snprintf(dst, sizeof(dst), "%s/%s", OVERRIDE_DIR, de->d_name);
        if (!copy_sparse_with_context(src, tmp, dst)) {
            ok = false;
            break;
        }
    }
    closedir(dir);

    if (ok) {
        ok = copy_sparse_with_context(
            PROP_DIR "/property_info",
            OVERRIDE_DIR "/.property_info.tmp",
            OVERRIDE_PROP_INFO);
    }
    return ok;
}

static bool run_rezetprop_value(const char *name, const char *value, bool bypass) {
    pid_t pid = fork();
    if (pid < 0) return false;
    if (pid == 0) {
        char *argv[6];
        int i = 0;
        argv[i++] = (char *)REZETPROP_BIN;
        if (bypass) argv[i++] = (char *)"-n";
        argv[i++] = (char *)name;
        argv[i++] = (char *)value;
        argv[i] = NULL;
        execv(REZETPROP_BIN, argv);
        _exit(127);
    }
    int status = 0;
    while (waitpid(pid, &status, 0) < 0 && errno == EINTR) {}
    if (!WIFEXITED(status) || WEXITSTATUS(status) != 0) return false;
    char check[PROP_VALUE_MAX + 1];
    int len = __system_property_get(name, check);
    if (len < 0) len = 0;
    check[len] = '\0';
    return len == (int)strlen(value) && strcmp(check, value) == 0;
}

static bool set_persist_prop(const char *name, const char *value) {
    return run_rezetprop_value(name, value, false);
}

static void set_override_active(bool active) {
    if (!run_rezetprop_value(OVERRIDE_ACTIVE_PROP, active ? "1" : "", true)) {
        log_msg("failed to update sys.pif.overrides");
    }
}

static const struct {
    const char *name;
    const char *value;
} SHIBA_PROFILE[] = {
    {"persist.sys.pif.version", "Pixel 8 (CP4A.261205.008.B2)"},
    {"persist.sys.pif.product", "shiba"},
    {"persist.sys.pif.device", "shiba"},
    {"persist.sys.pif.manufacturer", "Google"},
    {"persist.sys.pif.brand", "google"},
    {"persist.sys.pif.model", "Pixel 8"},
    {"persist.sys.pif.release", "17"},
    {"persist.sys.pif.incremental", "16937301"},
    {"persist.sys.pif.id", "CP4A.261205.008.B2"},
    {"persist.sys.pif.type", "user"},
    {"persist.sys.pif.tags", "release-keys"},
    {"persist.sys.pif.security_patch", "2026-12-05"},
    {"persist.sys.pif.first_api_level", "34"},
    {"persist.sys.pif.hardware", "null"},
    {"persist.sys.pif.sdk_int", "null"},
    {"persist.sys.pif.fingerprint",
     "google/shiba/shiba:17/CP4A.261205.008.B2/16937301:user/release-keys"},
};

static bool apply_shiba_profile(const char *success_log, const char *failure_log) {
    for (size_t i = 0; i < sizeof(SHIBA_PROFILE) / sizeof(SHIBA_PROFILE[0]); i++) {
        if (!set_persist_prop(SHIBA_PROFILE[i].name, SHIBA_PROFILE[i].value)) {
            log_msg(failure_log);
            return false;
        }
    }
    if (!set_persist_prop("persist.sys.unica.pif_profile_recommended", "1")) {
        log_msg(failure_log);
        return false;
    }
    log_msg(success_log);
    return true;
}

static bool pif_disabled(void) {
    char enabled[32];
    return read_clean_prop("persist.sys.unica.pif", enabled, sizeof(enabled)) &&
           (strcmp(enabled, "false") == 0 || strcmp(enabled, "0") == 0);
}

/* One-time migration for installs that received the old Android 18 beta
 * preview profile from the public catalog default. Pixel 8 (shiba, first API
 * 34 -> KeyMint 300) avoids depending on MODULE_HASH(724), which older
 * KeyStore2 providers may not expose. Any profile saved from Settings sets
 * the marker and is never replaced here. */
static bool migrate_legacy_profile(void) {
    if (pif_disabled()) return false;
    char marker[32];
    if (read_clean_prop("persist.sys.unica.pif_profile_recommended", marker, sizeof(marker)) &&
        strcmp(marker, "1") == 0) {
        return false;
    }
    char device[64];
    char build_id[128];
    if (!read_clean_prop("persist.sys.pif.device", device, sizeof(device)) ||
        !read_clean_prop("persist.sys.pif.id", build_id, sizeof(build_id))) {
        return false;
    }
    if (strcmp(device, "grizzly") != 0 || strcmp(build_id, "DP21.261204.009") != 0) {
        return false;
    }
    return apply_shiba_profile(
            "migrated legacy PIF profile to Pixel 8 (shiba)",
            "legacy PIF profile migration failed");
}

/* Seed a working default on clean installs (or after data migration) when the
 * user has never saved a profile. The marker preserves an explicit later clear
 * and PIF disabled state is left untouched. */
static bool seed_default_profile(void) {
    if (pif_disabled()) return false;
    char fingerprint[PROP_VALUE_MAX + 1];
    if (read_clean_prop("persist.sys.pif.fingerprint", fingerprint, sizeof(fingerprint))) {
        return false;
    }
    char seeded[32];
    if (read_clean_prop("persist.sys.unica.pif_default_seeded", seeded, sizeof(seeded)) &&
        strcmp(seeded, "1") == 0) {
        return false;
    }
    if (!apply_shiba_profile(
                "seeded default PIF profile: Pixel 8 (shiba)",
                "default PIF profile seed failed")) {
        return false;
    }
    return set_persist_prop("persist.sys.unica.pif_default_seeded", "1");
}

static bool run_rezetprop_file(const char *path) {
    pid_t pid = fork();
    if (pid < 0) {
        log_msg("fork rezetprop failed");
        return false;
    }
    if (pid == 0) {
        char *argv[] = {
            (char *)REZETPROP_BIN,
            (char *)"-n",
            (char *)"-f",
            (char *)path,
            NULL,
        };
        execv(REZETPROP_BIN, argv);
        _exit(127);
    }

    int status = 0;
    while (waitpid(pid, &status, 0) < 0 && errno == EINTR) {}
    if (!WIFEXITED(status) || WEXITSTATUS(status) != 0) {
        log_msg("rezetprop exited non-zero");
        return false;
    }
    return true;
}

static bool contains_key(const struct prop_entry *entries, size_t count, const char *name) {
    for (size_t i = 0; i < count; i++) {
        if (strcmp(entries[i].name, name) == 0) return true;
    }
    return false;
}

static size_t read_applied_keys(char keys[][MAX_NAME_LEN], size_t max_keys) {
    FILE *fp = fopen(APPLIED_KEYS_FILE, "re");
    if (!fp) return 0;
    size_t n = 0;
    char line[MAX_NAME_LEN + 8];
    while (n < max_keys && fgets(line, sizeof(line), fp) != NULL) {
        size_t len = strlen(line);
        while (len > 0 && (line[len - 1] == '\n' || line[len - 1] == '\r')) {
            line[--len] = '\0';
        }
        if (len > 0 && len < MAX_NAME_LEN) {
            snprintf(keys[n], MAX_NAME_LEN, "%s", line);
            n++;
        }
    }
    fclose(fp);
    return n;
}

static void write_applied_keys(const struct prop_entry *entries, size_t count) {
    if (count == 0) {
        unlink(APPLIED_KEYS_FILE);
        return;
    }
    char tmp[PATH_MAX];
    snprintf(tmp, sizeof(tmp), "%s.%d", APPLIED_KEYS_FILE, (int)getpid());
    unlink(tmp);
    int fd = open(tmp, O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC, 0600);
    if (fd < 0) return;
    for (size_t i = 0; i < count; i++) {
        if (dprintf(fd, "%s\n", entries[i].name) < 0) {
            close(fd);
            unlink(tmp);
            return;
        }
    }
    close(fd);
    if (rename(tmp, APPLIED_KEYS_FILE) != 0) {
        unlink(tmp);
    }
}

/* Android 17+ uses ro.appcompat_override.<name> props in the normal property
 * area. The properties are only consulted after Zygote reloads properties for
 * a process that requested --bind-mount-sysprop-overrides.
 * Never delete live property names (-d leaves holes in the property area);
 * restore removed keys to their base property value (or empty string). */
static bool apply_prefixed_overrides(const struct prop_entry *entries, size_t count) {
    char prev_keys[MAX_OVERRIDES][MAX_NAME_LEN];
    size_t prev_count = read_applied_keys(prev_keys, MAX_OVERRIDES);

    size_t stale_count = 0;
    for (size_t i = 0; i < prev_count; i++) {
        if (!contains_key(entries, count, prev_keys[i])) {
            stale_count++;
        }
    }
    if (count == 0 && stale_count == 0) {
        unlink(APPLIED_KEYS_FILE);
        return true;
    }

    char tmp[PATH_MAX];
    snprintf(tmp, sizeof(tmp), "%s/.pif_props.%d", PROP_DIR, (int)getpid());
    unlink(tmp);
    int fd = open(tmp, O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC, 0600);
    if (fd < 0) {
        log_msg("open prefix prop file failed");
        return false;
    }
    for (size_t i = 0; i < count; i++) {
        if (dprintf(fd, "%s%s=%s\n", OVERRIDE_PREFIX,
                    entries[i].name, entries[i].value) < 0) {
            close(fd);
            unlink(tmp);
            return false;
        }
    }
    for (size_t i = 0; i < prev_count; i++) {
        if (contains_key(entries, count, prev_keys[i])) continue;
        char base_val[PROP_VALUE_MAX + 1] = {0};
        int len = __system_property_get(prev_keys[i], base_val);
        if (len < 0) base_val[0] = '\0';
        else base_val[len] = '\0';
        if (dprintf(fd, "%s%s=%s\n", OVERRIDE_PREFIX,
                    prev_keys[i], base_val) < 0) {
            close(fd);
            unlink(tmp);
            return false;
        }
    }
    close(fd);

    bool ok = run_rezetprop_file(tmp);
    unlink(tmp);
    if (ok) {
        write_applied_keys(entries, count);
    }
    return ok;
}

static void clear_active_overrides(int sdk) {
    set_override_active(false);
    unlink(OVERRIDE_PROP_INFO);
    if (sdk >= 37) {
        apply_prefixed_overrides(NULL, 0);
    }
}

static bool apply_overrides(const struct prop_entry *entries, size_t count) {
    char prop_file_real[PATH_MAX];
    snprintf(prop_file_real, sizeof(prop_file_real), "%s/.pif_props.%d",
             OVERRIDE_DIR, (int)getpid());

    unlink(prop_file_real);
    int fd = open(prop_file_real, O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC, 0600);
    if (fd < 0) {
        log_msg("open .pif_props failed");
        return false;
    }
    for (size_t i = 0; i < count; i++) {
        if (dprintf(fd, "%s=%s\n", entries[i].name, entries[i].value) < 0) {
            close(fd);
            unlink(prop_file_real);
            return false;
        }
    }
    close(fd);

    if (unshare(CLONE_NEWNS) != 0) {
        unlink(prop_file_real);
        log_msg("unshare CLONE_NEWNS failed");
        return false;
    }
    if (mount(NULL, "/", NULL, MS_REC | MS_PRIVATE, NULL) != 0) {
        unlink(prop_file_real);
        log_msg("mount MS_PRIVATE failed");
        return false;
    }
    if (mount(OVERRIDE_DIR, PROP_DIR, NULL, MS_BIND, NULL) != 0) {
        unlink(prop_file_real);
        log_msg("bind mount appcompat_override failed");
        return false;
    }

    bool ok = run_rezetprop_file(prop_file_real);
    unlink(prop_file_real);
    return ok;
}

int main(int argc, char **argv) {
    if (argc > 1 && argv[1] != NULL && strcmp(argv[1], "--migrate") == 0) {
        migrate_legacy_profile();
        seed_default_profile();
        return 0;
    }
    int sdk = read_sdk_int();
    if (pif_disabled()) {
        clear_active_overrides(sdk);
        log_msg("PIF disabled; cleared appcompat override");
        return 0;
    }
    seed_default_profile();

    char fp[MAX_VAL_LEN] = {0};
    char product[MAX_VAL_LEN] = {0};
    char device[MAX_VAL_LEN] = {0};
    char manufacturer[MAX_VAL_LEN] = {0};
    char brand[MAX_VAL_LEN] = {0};
    char model[MAX_VAL_LEN] = {0};
    char release[MAX_VAL_LEN] = {0};
    char incremental[MAX_VAL_LEN] = {0};
    char build_id[MAX_VAL_LEN] = {0};
    char build_type[MAX_VAL_LEN] = {0};
    char build_tags[MAX_VAL_LEN] = {0};
    char security_patch[MAX_VAL_LEN] = {0};
    char first_api[MAX_VAL_LEN] = {0};
    char hardware[MAX_VAL_LEN] = {0};
    char sdk_int[MAX_VAL_LEN] = {0};

    read_clean_prop("persist.sys.pif.fingerprint", fp, sizeof(fp));
    read_clean_prop("persist.sys.pif.product", product, sizeof(product));
    read_clean_prop("persist.sys.pif.device", device, sizeof(device));
    read_clean_prop("persist.sys.pif.manufacturer", manufacturer, sizeof(manufacturer));
    read_clean_prop("persist.sys.pif.brand", brand, sizeof(brand));
    read_clean_prop("persist.sys.pif.model", model, sizeof(model));
    read_clean_prop("persist.sys.pif.release", release, sizeof(release));
    read_clean_prop("persist.sys.pif.incremental", incremental, sizeof(incremental));
    read_clean_prop("persist.sys.pif.id", build_id, sizeof(build_id));
    read_clean_prop("persist.sys.pif.type", build_type, sizeof(build_type));
    read_clean_prop("persist.sys.pif.tags", build_tags, sizeof(build_tags));
    read_clean_prop("persist.sys.pif.security_patch", security_patch, sizeof(security_patch));
    read_clean_prop("persist.sys.pif.first_api_level", first_api, sizeof(first_api));
    read_clean_prop("persist.sys.pif.hardware", hardware, sizeof(hardware));
    read_clean_prop("persist.sys.pif.sdk_int", sdk_int, sizeof(sdk_int));

    if (!fp[0]) {
        clear_active_overrides(sdk);
        log_msg("no PIF fingerprint configured");
        return 0;
    }

    parse_fingerprint(fp, brand, sizeof(brand), product, sizeof(product),
                      device, sizeof(device), release, sizeof(release),
                      build_id, sizeof(build_id), incremental, sizeof(incremental),
                      build_type, sizeof(build_type), build_tags, sizeof(build_tags));

    if (strcasecmp(release, "CANARY") == 0) {
        if (!read_clean_prop("ro.build.version.release", release, sizeof(release))) {
            release[0] = '\0';
        }
    }

    struct prop_entry entries[MAX_OVERRIDES];
    size_t count = 0;

    for (size_t i = 0; i < sizeof(PARTITIONS) / sizeof(PARTITIONS[0]); i++) {
        const char *part = PARTITIONS[i];
        char key[MAX_NAME_LEN];

        snprintf(key, sizeof(key), "ro.product.%smanufacturer", part);
        add_override(entries, &count, key, manufacturer);
        snprintf(key, sizeof(key), "ro.product.%sbrand", part);
        add_override(entries, &count, key, brand);
        snprintf(key, sizeof(key), "ro.product.%smodel", part);
        add_override(entries, &count, key, model);
        snprintf(key, sizeof(key), "ro.product.%sdevice", part);
        add_override(entries, &count, key, device);
        snprintf(key, sizeof(key), "ro.product.%sname", part);
        add_override(entries, &count, key, product);

        snprintf(key, sizeof(key), "ro.%sbuild.fingerprint", part);
        add_override(entries, &count, key, fp);
        snprintf(key, sizeof(key), "ro.%sbuild.id", part);
        add_override(entries, &count, key, build_id);
        snprintf(key, sizeof(key), "ro.%sbuild.type", part);
        add_override(entries, &count, key, build_type);
        snprintf(key, sizeof(key), "ro.%sbuild.tags", part);
        add_override(entries, &count, key, build_tags);
        snprintf(key, sizeof(key), "ro.%sbuild.version.release", part);
        add_override(entries, &count, key, release);
        snprintf(key, sizeof(key), "ro.%sbuild.version.incremental", part);
        add_override(entries, &count, key, incremental);
        snprintf(key, sizeof(key), "ro.%sbuild.security_patch", part);
        add_override(entries, &count, key, security_patch);
        snprintf(key, sizeof(key), "ro.%sbuild.version.security_patch", part);
        add_override(entries, &count, key, security_patch);
        snprintf(key, sizeof(key), "ro.%sbuild.version.real_security_patch", part);
        add_override(entries, &count, key, security_patch);
    }

    add_override(entries, &count, "ro.product.manufacturer_for_attestation", manufacturer);
    add_override(entries, &count, "ro.product.brand_for_attestation", brand);
    add_override(entries, &count, "ro.product.model_for_attestation", model);
    add_override(entries, &count, "ro.product.device_for_attestation", device);
    add_override(entries, &count, "ro.product.name_for_attestation", product);
    add_override(entries, &count, "ro.unica.fingerprint", fp);
    add_override(entries, &count, "ro.build.version.base_os", fp);
    add_override(entries, &count, "ro.build.version.base_os.from_build_opt", fp);
    add_override(entries, &count, "ro.build.version.release_or_codename", release);
    add_override(entries, &count, "ro.build.version.release_or_preview_display", release);
    add_override(entries, &count, "ro.build.product", device);
    add_override(entries, &count, "ro.build.display.id", build_id);
    if (product[0] && build_type[0]) {
        char flavor[MAX_VAL_LEN];
        snprintf(flavor, sizeof(flavor), "%s-%s", product, build_type);
        add_override(entries, &count, "ro.build.flavor", flavor);
        if (release[0] && build_id[0] && incremental[0] && build_tags[0]) {
            char desc[MAX_VAL_LEN];
            snprintf(desc, sizeof(desc), "%s %s %s %s %s",
                     flavor, release, build_id, incremental, build_tags);
            add_override(entries, &count, "ro.build.description", desc);
        }
    }
    add_override(entries, &count, "ro.product.first_api_level", first_api);
    add_override(entries, &count, "ro.board.first_api_level", first_api);
    add_override(entries, &count, "ro.board.api_level", first_api);
    add_override(entries, &count, "ro.vendor.api_level", first_api);
    add_override(entries, &count, "ro.vendor.radio.first_api_level", first_api);
    if (sdk_int[0]) {
        add_override(entries, &count, "ro.build.version.sdk", sdk_int);
        char sdk_full[MAX_VAL_LEN];
        snprintf(sdk_full, sizeof(sdk_full), "%s.0", sdk_int);
        add_override(entries, &count, "ro.build.version.sdk_full", sdk_full);
    }
    add_override(entries, &count, "ro.hardware", hardware);
    add_override(entries, &count, "init.svc.adbd", "stopped");
    add_override(entries, &count, "sys.usb.state", "mtp");

    if (count == 0) {
        clear_active_overrides(sdk);
        return 0;
    }

    if (sdk >= 37) {
        if (!apply_prefixed_overrides(entries, count)) {
            set_override_active(false);
            return 1;
        }
        set_override_active(true);
        char summary[128];
        snprintf(summary, sizeof(summary),
                 "synced %zu ro.appcompat_override properties", count);
        log_msg(summary);
        return 0;
    }

    if (!clone_property_dir()) {
        set_override_active(false);
        unlink(OVERRIDE_PROP_INFO);
        return 1;
    }

    if (!apply_overrides(entries, count)) {
        set_override_active(false);
        unlink(OVERRIDE_PROP_INFO);
        return 1;
    }
    set_override_active(true);

    char summary[96];
    snprintf(summary, sizeof(summary), "synced %zu native appcompat overrides", count);
    log_msg(summary);
    return 0;
}
