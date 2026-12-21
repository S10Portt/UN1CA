/*
 * SPDX-License-Identifier: Apache-2.0
 */
package io.mesalabs.unica.settings.pif;

/** Known Pixel launch API table aligned with Evolution X / ColorOS KR PIF profiles. */
public final class PixelProfiles {
    private PixelProfiles() {}

    public static String initialSdk(String device, String fallback) {
        if (device == null) return fallback;
        switch (device) {
            case "oriole":
            case "raven":
                return "31";
            case "bluejay":
                return "32";
            case "panther":
            case "cheetah":
            case "lynx":
            case "felix":
            case "tangorpro":
                return "33";
            case "shiba":
            case "husky":
            case "akita":
            case "tokay":
            case "caiman":
            case "komodo":
            case "comet":
                return "34";
            case "tegu":
                return "35";
            case "frankel":
            case "blazer":
            case "mustang":
            case "rango":
            case "stallion":
                return "36";
            case "cubs":
            case "grizzly":
            case "kodiak":
            case "yogi":
                return "37";
            default:
                return fallback;
        }
    }
}
