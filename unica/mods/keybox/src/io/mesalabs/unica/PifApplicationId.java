/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
package io.mesalabs.unica;

import android.content.Context;
import android.content.pm.PackageInfo;
import android.content.pm.PackageManager;
import android.content.pm.Signature;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collection;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/** AttestationApplicationId: own UID packages and full signing lineage. */
public final class PifApplicationId {
    private PifApplicationId() {}

    private static byte[] set(Collection<byte[]> rows) {
        List<byte[]> sorted = new ArrayList<>(rows);
        sorted.sort((a, b) -> {
            for (int i = 0; i < Math.min(a.length, b.length); i++) {
                int c = Integer.compare(a[i] & 255, b[i] & 255);
                if (c != 0) return c;
            }
            return Integer.compare(a.length, b.length);
        });
        List<byte[]> unique = new ArrayList<>();
        for (byte[] row : sorted) {
            if (unique.isEmpty() || !Arrays.equals(unique.get(unique.size() - 1), row)) {
                unique.add(row);
            }
        }
        return PifAttestation.der(0x31, PifAttestation.join(unique));
    }

    public static byte[] encode(String[] names, long[] versions, byte[][] digests) {
        if (names == null || versions == null || digests == null
                || names.length == 0 || names.length != versions.length || names.length > 64
                || digests.length == 0 || digests.length > 64) {
            throw new IllegalArgumentException("Invalid application identity");
        }
        List<byte[]> packages = new ArrayList<>();
        List<byte[]> signers = new ArrayList<>();
        Map<String, Long> seen = new HashMap<>();
        for (int i = 0; i < names.length; i++) {
            if (names[i] == null || names[i].isEmpty() || versions[i] < 0) {
                throw new IllegalArgumentException("Invalid package identity");
            }
            Long previous = seen.put(names[i], versions[i]);
            if (previous != null && previous != versions[i]) {
                throw new IllegalArgumentException("Conflicting package versions");
            }
            packages.add(PifAttestation.der(0x30, PifAttestation.join(Arrays.asList(
                    PifAttestation.der(4, names[i].getBytes(StandardCharsets.UTF_8)),
                    PifAttestation.integer(versions[i])))));
        }
        for (byte[] digest : digests) {
            if (digest == null || digest.length != 32) {
                throw new IllegalArgumentException("Invalid signer digest");
            }
            signers.add(PifAttestation.der(4, digest));
        }
        return PifAttestation.der(0x30, PifAttestation.join(Arrays.asList(set(packages), set(signers))));
    }

    public static byte[] current(int uid) throws Exception {
        Class<?> thread = Class.forName("android.app.ActivityThread");
        Context context = (Context) thread.getMethod("currentApplication").invoke(null);
        if (context == null) {
            Object instance = thread.getMethod("currentActivityThread").invoke(null);
            if (instance != null) {
                context = (Context) thread.getMethod("getSystemContext").invoke(instance);
            }
        }
        if (context == null) throw new IllegalStateException("Application context unavailable");
        PackageManager pm = context.getPackageManager();
        String[] names = pm.getPackagesForUid(uid);
        if (names == null || names.length == 0) throw new IllegalStateException("UID has no packages");
        long[] versions = new long[names.length];
        List<byte[]> hashes = new ArrayList<>();
        MessageDigest sha = MessageDigest.getInstance("SHA-256");
        for (int i = 0; i < names.length; i++) {
            PackageInfo info = pm.getPackageInfo(names[i], PackageManager.GET_SIGNING_CERTIFICATES);
            versions[i] = info.getLongVersionCode();
            if (info.signingInfo == null) throw new IllegalStateException("Signer information unavailable");
            Signature[] signers = info.signingInfo.hasMultipleSigners()
                    ? info.signingInfo.getApkContentsSigners()
                    : info.signingInfo.getSigningCertificateHistory();
            if (signers == null || signers.length == 0) {
                throw new IllegalStateException("Signer information empty");
            }
            for (Signature signer : signers) hashes.add(sha.digest(signer.toByteArray()));
        }
        return encode(names, versions, hashes.toArray(new byte[0][]));
    }
}
