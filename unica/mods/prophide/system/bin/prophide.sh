#!/system/bin/sh
# https://android.googlesource.com/platform/external/avb/+/88b13e12a0ebe3c5195dbb5f48ba00ec896d1517

EMPTY_SHA="e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"

CUR_VB_DIGEST="$(dd if=/dev/block/by-name/vbmeta bs=1 count=VB_SIZE 2> /dev/null | sha256sum -b)"
if [ -z "$CUR_VB_DIGEST" ] || [ "$CUR_VB_DIGEST" = "$EMPTY_SHA" ]; then
    CUR_VB_DIGEST="VB_DIGEST"
fi

CUR_PK_DIGEST="$(dd if=/dev/block/by-name/vbmeta bs=1 skip=PK_OFFSET count=PK_SIZE 2> /dev/null | sha256sum -b)"
if [ -z "$CUR_PK_DIGEST" ] || [ "$CUR_PK_DIGEST" = "$EMPTY_SHA" ]; then
    CUR_PK_DIGEST="PK_DIGEST"
fi

rezetprop -n ro.boot.flash.locked "1"
rezetprop -n ro.boot.vbmeta.avb_version "1.3"
rezetprop -n ro.boot.vbmeta.device_state "locked"
# Preserve vbmeta digests if already set earlier in boot by an attestation module.
[ -n "$(getprop ro.boot.vbmeta.digest)" ] || \
    rezetprop -n ro.boot.vbmeta.digest "$CUR_VB_DIGEST"
rezetprop -n ro.boot.vbmeta.hash_alg "sha256"
rezetprop -n ro.boot.vbmeta.invalidate_on_error "yes"
[ -n "$(getprop ro.boot.vbmeta.public_key_digest)" ] || \
    rezetprop -n ro.boot.vbmeta.public_key_digest "$CUR_PK_DIGEST"
rezetprop -n ro.boot.vbmeta.size "VB_SIZE"
rezetprop -n ro.boot.warranty_bit "0"
rezetprop -n ro.warranty_bit "0"
rezetprop -n ro.boot.verifiedbootstate "green"
rezetprop -n ro.boot.veritymode "enforcing"
rezetprop -n ro.vendor.boot.warranty_bit "0"
rezetprop -n ro.vendor.warranty_bit "0"
rezetprop -n ro.oem_unlock_supported "0"
rezetprop -n ro.is_ever_orange "0"
rezetprop -n ro.secureboot.devicelock "1"
rezetprop -n ro.secureboot.lockstate "locked"
rezetprop -n vendor.boot.vbmeta.device_state "locked"
rezetprop -n vendor.boot.verifiedbootstate "green"
rezetprop -n ro.vendor.build.security_patch "$(getprop ro.build.version.security_patch)"

/system/bin/pif_prop_sync
