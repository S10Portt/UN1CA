/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
package io.mesalabs.unica;

import java.util.Collection;
import java.util.Map;
import java.util.WeakHashMap;

/** Per-request Keystore attestation eligibility and fallback policy. */
public final class PifRequestPolicy {
    private static final Map<Object, Integer> levels = new WeakHashMap<>();

    private PifRequestPolicy() {}

    public static synchronized void recordSecurityLevel(Object receiver, int level) {
        if (receiver == null) return;
        levels.put(receiver, level);
    }

    public static synchronized Integer securityLevelOf(Object receiver) {
        return receiver == null ? null : levels.get(receiver);
    }

    public static boolean allows(Object receiver, Object descriptor, Collection<?> arguments) {
        Integer level = securityLevelOf(receiver);
        return level != null && level == 1 && allows(descriptor, arguments);
    }

    public static boolean eligible(
            String alias,
            int algorithm,
            boolean challenge,
            boolean strongBox,
            boolean signing) {
        return alias != null && !alias.isEmpty() && challenge && signing && !strongBox
                && (algorithm == 1 || algorithm == 3)
                && !"TrickyStoreTeeCheck".equals(alias)
                && !"trickystore_attestation_key".equals(alias);
    }

    public static boolean mayFallbackAfter(Throwable failure) {
        if (failure instanceof java.lang.reflect.InvocationTargetException) {
            failure = ((java.lang.reflect.InvocationTargetException) failure).getCause();
        }
        if (failure == null) return false;
        String name = failure.getClass().getName();
        Integer code = null;
        try {
            if ("android.os.ServiceSpecificException".equals(name)) {
                code = failure.getClass().getField("errorCode").getInt(failure);
            } else if ("android.security.KeyStoreException".equals(name)) {
                code = (Integer) failure.getClass().getMethod("getErrorCode").invoke(failure);
            }
        } catch (ReflectiveOperationException | RuntimeException ignored) {
            return false;
        }
        if (code == null) return false;
        // KeyMint KEYMINT_NOT_CONFIGURED / ATTESTATION_KEYS_NOT_PROVISIONED / CANNOT_ATTEST_IDS,
        // and Keystore2 OUT_OF_KEYS plus API 34+ refinements.
        return code == -49 || code == -64 || code == -66 || code == -74 || code == -75
                || (code >= 22 && code <= 26);
    }

    public static boolean allowsFallback(Collection<?> arguments) {
        if (arguments == null) return false;
        boolean noAuth = false;
        boolean hasPadding = false;
        int algorithm = -1;
        int keySize = -1;
        try {
            for (Object parameter : arguments) {
                Class<?> type = parameter.getClass();
                int tag = type.getField("tag").getInt(parameter);
                Object value = type.getField("value").get(parameter);
                switch (tag) {
                    case 0x10000002:
                        algorithm = (Integer) value.getClass().getMethod("getAlgorithm").invoke(value);
                        break;
                    case 0x30000003:
                        keySize = (Integer) value.getClass().getMethod("getInteger").invoke(value);
                        break;
                    case 0x900002c4:
                    case 0x900002c5:
                    case 0x700000ca: // INCLUDE_UNIQUE_ID is generation-only
                    case 0x800003ee:
                    case 0x900003ef:
                    case 0x600003f0:
                    case 0x600003f1:
                    case 0x900002c6:
                    case 0x900002c7:
                    case 0x900002c8:
                    case 0x900002cc:
                    case 0x900002cd:
                        // Public device properties and preserved certificate tags are allowed.
                        // Serial/IMEI/MEID/second IMEI stay rejected intentionally.
                        break;
                    case 0x20000006:
                        hasPadding = true;
                        int padding = (Integer) value.getClass().getMethod("getPaddingMode").invoke(value);
                        if (padding != 3 && padding != 5) return false;
                        break;
                    case 0x10000130:
                        if (((Integer) value.getClass().getMethod("getSecurityLevel").invoke(value)) != 1) {
                            return false;
                        }
                        break;
                    case 0x20000001:
                        int purpose = (Integer) value.getClass().getMethod("getKeyPurpose").invoke(value);
                        if (purpose != 2 && purpose != 3) return false;
                        break;
                    case 0x20000005:
                        int digest = (Integer) value.getClass().getMethod("getDigest").invoke(value);
                        if (digest < 0 || digest > 6) return false;
                        break;
                    case 0x1000000a:
                        if (((Integer) value.getClass().getMethod("getEcCurve").invoke(value)) != 1) {
                            return false;
                        }
                        break;
                    case 0x500000c8:
                        if (((Long) value.getClass().getMethod("getLongInteger").invoke(value)) != 65537L) {
                            return false;
                        }
                        break;
                    case 0x700001f7:
                        noAuth = Boolean.TRUE.equals(value.getClass().getMethod("getBoolValue").invoke(value));
                        break;
                    default:
                        return false;
                }
            }
            return noAuth && ((algorithm == 3 && keySize == 256 && !hasPadding)
                    || (algorithm == 1 && (keySize == 2048 || keySize == 3072 || keySize == 4096)));
        } catch (ReflectiveOperationException | RuntimeException e) {
            return false;
        }
    }

    public static boolean allowsMetadata(Object metadata) {
        if (metadata == null) return false;
        try {
            // StrongBox results must retain their native attestation untouched.
            return metadata.getClass().getField("keySecurityLevel").getInt(metadata) != 2;
        } catch (ReflectiveOperationException | RuntimeException e) {
            return false;
        }
    }

    public static boolean allows(Object descriptor, Collection<?> arguments) {
        if (descriptor == null || arguments == null) return false;
        try {
            int domain = descriptor.getClass().getField("domain").getInt(descriptor);
            if (domain != 0) return false;
            String alias = (String) descriptor.getClass().getField("alias").get(descriptor);
            int algorithm = -1;
            boolean challenge = false;
            boolean strongBox = false;
            boolean signing = false;
            boolean supportedCurve = true;
            for (Object parameter : arguments) {
                Class<?> type = parameter.getClass();
                int tag = type.getField("tag").getInt(parameter);
                Object value = type.getField("value").get(parameter);
                if (tag == 0x10000002) {
                    algorithm = (Integer) value.getClass().getMethod("getAlgorithm").invoke(value);
                } else if (tag == 0x900002c4) {
                    byte[] bytes = (byte[]) value.getClass().getMethod("getBlob").invoke(value);
                    challenge = bytes != null;
                } else if (tag == 0x10000130) {
                    strongBox |= ((Integer) value.getClass().getMethod("getSecurityLevel").invoke(value)) == 2;
                } else if (tag == 0x1000000a) {
                    // Software fallback supports P-256 only; Curve25519 stays native.
                    supportedCurve &= ((Integer) value.getClass().getMethod("getEcCurve").invoke(value)) == 1;
                } else if (tag == 0x20000001) {
                    signing |= ((Integer) value.getClass().getMethod("getKeyPurpose").invoke(value)) == 2;
                }
            }
            return supportedCurve && eligible(alias, algorithm, challenge, strongBox, signing);
        } catch (ReflectiveOperationException | RuntimeException e) {
            return false;
        }
    }
}
