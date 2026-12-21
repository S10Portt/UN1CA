/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
package io.mesalabs.unica;

import android.os.SemSystemProperties;
import java.io.File;
import java.io.FileInputStream;
import javax.xml.parsers.SAXParserFactory;
import org.xml.sax.Attributes;
import org.xml.sax.InputSource;
import org.xml.sax.SAXException;
import org.xml.sax.helpers.DefaultHandler;

/** Optional, cached KeyMint discovery. No provisioning, property writes or key generation. */
public final class PifKeyMintVersion {
    private static volatile int cached; // 0 = unqueried, -1 = unavailable.

    private PifKeyMintVersion() {}

    public static int get() {
        int version = cached;
        if (version != 0) return version;
        synchronized (PifKeyMintVersion.class) {
            if (cached != 0) return cached;
            int detected;
            try {
                int declared = declaredVersion();
                if (declared < 1) declared = vintfVersion();
                detected = minKnown(declared, runningVersion());
            } catch (RuntimeException | LinkageError unavailable) {
                detected = -1;
            }
            cached = detected > 0 ? detected : -1;
            return cached;
        }
    }

    static int minKnown(int a, int b) {
        return a < 1 ? b : (b < 1 ? a : Math.min(a, b));
    }

    private static int runningVersion() {
        try {
            Class<?> binder = Class.forName("android.os.IBinder");
            Object service = Class.forName("android.os.ServiceManager")
                    .getMethod("checkService", String.class)
                    .invoke(null, "android.hardware.security.keymint.IKeyMintDevice/default");
            if (service == null) return -1;
            Object device = Class.forName("android.hardware.security.keymint.IKeyMintDevice$Stub")
                    .getMethod("asInterface", binder).invoke(null, service);
            int version = (Integer) Class.forName("android.hardware.security.keymint.IKeyMintDevice")
                    .getMethod("getInterfaceVersion").invoke(device);
            return validVersion(version);
        } catch (ReflectiveOperationException | RuntimeException | LinkageError unavailable) {
            return -1;
        }
    }

    private static int vintfVersion() {
        try {
            String[] entries = (String[]) Class.forName("android.os.VintfObject")
                    .getMethod("getHalNamesAndVersions").invoke(null);
            int version = -1;
            if (entries != null) {
                for (String entry : entries) {
                    String prefix = "android.hardware.security.keymint@";
                    if (entry != null && entry.startsWith(prefix)) {
                        try {
                            version = minKnown(version, validVersion(Integer.parseInt(entry.substring(prefix.length()))));
                        } catch (NumberFormatException ignored) { }
                    }
                }
            }
            return version;
        } catch (ReflectiveOperationException | RuntimeException | LinkageError unavailable) {
            return -1;
        }
    }

    private static int validVersion(int version) {
        return version > 0 && version < 100 ? version : -1;
    }

    private static int declaredVersion() {
        int version = -1;
        String sku;
        try {
            sku = SemSystemProperties.get("ro.boot.product.hardware.sku", "");
        } catch (RuntimeException | LinkageError unavailable) {
            sku = "";
        }
        for (String directory : new String[]{"/vendor/etc/vintf", "/odm/etc/vintf",
                "/system/etc/vintf", "/system_ext/etc/vintf"}) {
            File dir = new File(directory);
            version = minKnown(version, readManifest(new File(dir, "manifest.xml")));
            if (sku != null && sku.matches("[A-Za-z0-9_.-]+")) {
                version = minKnown(version, readManifest(new File(dir, "manifest_" + sku + ".xml")));
            }
            File[] fragments = new File(dir, "manifest").listFiles();
            if (fragments != null) {
                for (File fragment : fragments) {
                    if (fragment.isFile() && fragment.getName().endsWith(".xml")) {
                        version = minKnown(version, readManifest(fragment));
                    }
                }
            }
        }
        return version;
    }

    static int readManifest(File file) {
        if (!file.isFile()) return -1;
        try (FileInputStream input = new FileInputStream(file)) {
            SAXParserFactory factory = SAXParserFactory.newInstance();
            factory.setNamespaceAware(true);
            factory.setFeature("http://xml.org/sax/features/external-general-entities", false);
            factory.setFeature("http://xml.org/sax/features/external-parameter-entities", false);
            Manifest handler = new Manifest();
            org.xml.sax.XMLReader reader = factory.newSAXParser().getXMLReader();
            reader.setEntityResolver((publicId, systemId) -> {
                throw new SAXException("External entity rejected");
            });
            reader.setContentHandler(handler);
            reader.setErrorHandler(handler);
            reader.parse(new InputSource(input));
            return handler.found;
        } catch (Exception | LinkageError unavailable) {
            return -1;
        }
    }

    private static final class Manifest extends DefaultHandler {
        int depth, halDepth = -1, interfaceDepth = -1, found = -1;
        boolean aidl, matched, defaultInstance;
        String halName, version, interfaceName;
        final StringBuilder text = new StringBuilder();

        @Override
        public void startElement(String uri, String local, String q, Attributes attrs) {
            depth++;
            text.setLength(0);
            if ("hal".equals(local) && halDepth < 0) {
                halDepth = depth;
                aidl = "aidl".equals(attrs.getValue("format"));
                halName = version = null;
                matched = false;
            } else if (aidl && halDepth > 0 && "interface".equals(local)) {
                interfaceDepth = depth;
                interfaceName = null;
                defaultInstance = false;
            }
        }

        @Override
        public void characters(char[] chars, int start, int length) {
            text.append(chars, start, length);
        }

        @Override
        public void endElement(String uri, String local, String q) {
            String value = text.toString().trim();
            if (aidl && halDepth > 0) {
                if ("name".equals(local)) {
                    if (interfaceDepth > 0 && depth == interfaceDepth + 1) interfaceName = value;
                    else if (depth == halDepth + 1) halName = value;
                } else if ("version".equals(local) && depth == halDepth + 1) {
                    version = value;
                } else if ("instance".equals(local) && depth == interfaceDepth + 1) {
                    defaultInstance |= "default".equals(value);
                } else if ("fqname".equals(local) && depth == halDepth + 1) {
                    matched |= "IKeyMintDevice/default".equals(value)
                            || value.endsWith("::IKeyMintDevice/default");
                }
                if ("interface".equals(local) && depth == interfaceDepth) {
                    matched |= "IKeyMintDevice".equals(interfaceName) && defaultInstance;
                    interfaceDepth = -1;
                }
                if ("hal".equals(local) && depth == halDepth) {
                    if ("android.hardware.security.keymint".equals(halName) && matched) {
                        int parsed = 1;
                        try {
                            if (version != null) parsed = Integer.parseInt(version);
                        } catch (NumberFormatException invalid) {
                            parsed = -1;
                        }
                        found = minKnown(found, validVersion(parsed));
                    }
                }
            }
            if ("hal".equals(local) && depth == halDepth) {
                halDepth = interfaceDepth = -1;
                aidl = false;
            }
            depth--;
            text.setLength(0);
        }
    }
}
