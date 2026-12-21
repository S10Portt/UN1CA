/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
package io.mesalabs.unica;

/** Keybox material provider contract. */
public interface IKeyboxProvider {
    boolean hasKeybox();
    String getEcPrivateKey();
    String[] getEcCertificateChain();
    String getRsaPrivateKey();
    String[] getRsaCertificateChain();
}
