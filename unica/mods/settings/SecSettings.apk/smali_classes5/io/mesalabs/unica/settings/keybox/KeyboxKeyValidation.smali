.class final Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation;
.super Ljava/lang/Object;
.source "KeyboxKeyValidation.java"


# annotations
.annotation system Ldalvik/annotation/MemberClasses;
    value = {
        Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;
    }
.end annotation


# direct methods
.method private constructor <init>()V
    .locals 0

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    return-void
.end method

.method static validate(Ljava/lang/String;[BLjava/util/List;)[B
    .locals 17
    .annotation system Ldalvik/annotation/Signature;
        value = {
            "(",
            "Ljava/lang/String;",
            "[B",
            "Ljava/util/List<",
            "Ljava/security/cert/X509Certificate;",
            ">;)[B"
        }
    .end annotation

    .annotation system Ldalvik/annotation/Throws;
        value = {
            Ljava/lang/Exception;
        }
    .end annotation

    move-object/from16 v1, p1

    move-object/from16 v2, p2

    const-string v0, "rsa"

    move-object/from16 v3, p0

    invoke-virtual {v0, v3}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v0

    const-string v3, "RSA"

    if-eqz v0, :cond_12

    move-object v4, v3

    goto :goto_15

    :cond_12
    const-string v0, "EC"

    move-object v4, v0

    :goto_15
    const/4 v5, 0x0

    invoke-interface {v2, v5}, Ljava/util/List;->get(I)Ljava/lang/Object;

    move-result-object v0

    check-cast v0, Ljava/security/cert/X509Certificate;

    invoke-virtual {v0}, Ljava/security/cert/X509Certificate;->getPublicKey()Ljava/security/PublicKey;

    move-result-object v6

    invoke-interface {v6}, Ljava/security/PublicKey;->getAlgorithm()Ljava/lang/String;

    move-result-object v0

    invoke-virtual {v4, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v0

    if-eqz v0, :cond_22a

    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;

    invoke-direct {v0, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;-><init>([B)V

    const/16 v7, 0x30

    invoke-virtual {v0, v7}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->read(I)[B

    invoke-virtual {v0}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->end()V

    invoke-static {v4}, Ljava/security/KeyFactory;->getInstance(Ljava/lang/String;)Ljava/security/KeyFactory;

    move-result-object v0

    :try_start_3b
    new-instance v8, Ljava/security/spec/PKCS8EncodedKeySpec;

    invoke-direct {v8, v1}, Ljava/security/spec/PKCS8EncodedKeySpec;-><init>([B)V

    invoke-virtual {v0, v8}, Ljava/security/KeyFactory;->generatePrivate(Ljava/security/spec/KeySpec;)Ljava/security/PrivateKey;

    move-result-object v0
    :try_end_44
    .catch Ljava/security/spec/InvalidKeySpecException; {:try_start_3b .. :try_end_44} :catch_46

    goto/16 :goto_168

    :catch_46
    move-exception v0

    invoke-static {v4}, Ljava/security/KeyFactory;->getInstance(Ljava/lang/String;)Ljava/security/KeyFactory;

    move-result-object v0

    new-instance v8, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;

    invoke-direct {v8, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;-><init>([B)V

    new-instance v1, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;

    invoke-virtual {v8, v7}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->read(I)[B

    move-result-object v9

    invoke-direct {v1, v9}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;-><init>([B)V

    invoke-virtual {v8}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->end()V

    invoke-virtual {v1}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->integer()Ljava/math/BigInteger;

    move-result-object v8

    invoke-virtual {v3, v4}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v9

    if-eqz v9, :cond_a2

    sget-object v7, Ljava/math/BigInteger;->ZERO:Ljava/math/BigInteger;

    invoke-virtual {v7, v8}, Ljava/math/BigInteger;->equals(Ljava/lang/Object;)Z

    move-result v7

    if-eqz v7, :cond_9c

    new-instance v8, Ljava/security/spec/RSAPrivateCrtKeySpec;

    invoke-virtual {v1}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->integer()Ljava/math/BigInteger;

    move-result-object v9

    invoke-virtual {v1}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->integer()Ljava/math/BigInteger;

    move-result-object v10

    invoke-virtual {v1}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->integer()Ljava/math/BigInteger;

    move-result-object v11

    invoke-virtual {v1}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->integer()Ljava/math/BigInteger;

    move-result-object v12

    invoke-virtual {v1}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->integer()Ljava/math/BigInteger;

    move-result-object v13

    invoke-virtual {v1}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->integer()Ljava/math/BigInteger;

    move-result-object v14

    invoke-virtual {v1}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->integer()Ljava/math/BigInteger;

    move-result-object v15

    invoke-virtual {v1}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->integer()Ljava/math/BigInteger;

    move-result-object v16

    invoke-direct/range {v8 .. v16}, Ljava/security/spec/RSAPrivateCrtKeySpec;-><init>(Ljava/math/BigInteger;Ljava/math/BigInteger;Ljava/math/BigInteger;Ljava/math/BigInteger;Ljava/math/BigInteger;Ljava/math/BigInteger;Ljava/math/BigInteger;Ljava/math/BigInteger;)V

    invoke-virtual {v0, v8}, Ljava/security/KeyFactory;->generatePrivate(Ljava/security/spec/KeySpec;)Ljava/security/PrivateKey;

    move-result-object v0

    invoke-virtual {v1}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->end()V

    goto/16 :goto_168

    :cond_9c
    new-instance v0, Ljava/security/GeneralSecurityException;

    invoke-direct {v0}, Ljava/security/GeneralSecurityException;-><init>()V

    throw v0

    :cond_a2
    sget-object v9, Ljava/math/BigInteger;->ONE:Ljava/math/BigInteger;

    invoke-virtual {v9, v8}, Ljava/math/BigInteger;->equals(Ljava/lang/Object;)Z

    move-result v8

    if-eqz v8, :cond_224

    instance-of v8, v6, Ljava/security/interfaces/ECPublicKey;

    if-eqz v8, :cond_224

    const/4 v8, 0x4

    invoke-virtual {v1, v8}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->read(I)[B

    move-result-object v8

    move-object v9, v6

    check-cast v9, Ljava/security/interfaces/ECPublicKey;

    new-instance v10, Ljava/math/BigInteger;

    const/4 v11, 0x1

    invoke-direct {v10, v11, v8}, Ljava/math/BigInteger;-><init>(I[B)V

    invoke-interface {v9}, Ljava/security/interfaces/ECPublicKey;->getParams()Ljava/security/spec/ECParameterSpec;

    move-result-object v12

    invoke-virtual {v12}, Ljava/security/spec/ECParameterSpec;->getOrder()Ljava/math/BigInteger;

    move-result-object v12

    invoke-virtual {v12}, Ljava/math/BigInteger;->bitLength()I

    move-result v12

    add-int/lit8 v12, v12, 0x7

    div-int/lit8 v12, v12, 0x8

    array-length v13, v8

    if-eqz v13, :cond_21e

    array-length v13, v8

    add-int/2addr v12, v11

    if-gt v13, v12, :cond_21e

    array-length v11, v8

    if-ne v11, v12, :cond_da

    aget-byte v8, v8, v5

    if-nez v8, :cond_21e

    :cond_da
    invoke-virtual {v10}, Ljava/math/BigInteger;->signum()I

    move-result v8

    if-eqz v8, :cond_21e

    invoke-interface {v9}, Ljava/security/interfaces/ECPublicKey;->getParams()Ljava/security/spec/ECParameterSpec;

    move-result-object v8

    invoke-virtual {v8}, Ljava/security/spec/ECParameterSpec;->getOrder()Ljava/math/BigInteger;

    move-result-object v8

    invoke-virtual {v10, v8}, Ljava/math/BigInteger;->compareTo(Ljava/math/BigInteger;)I

    move-result v8

    if-gez v8, :cond_21e

    const/16 v8, 0xa0

    invoke-virtual {v1, v8}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->has(I)Z

    move-result v11

    if-eqz v11, :cond_13c

    new-instance v11, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;

    invoke-virtual {v1, v8}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->read(I)[B

    move-result-object v8

    invoke-direct {v11, v8}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;-><init>([B)V

    const/4 v8, 0x6

    invoke-virtual {v11, v8}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->read(I)[B

    move-result-object v12

    invoke-virtual {v11}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->end()V

    new-instance v11, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;

    invoke-interface {v6}, Ljava/security/PublicKey;->getEncoded()[B

    move-result-object v13

    invoke-direct {v11, v13}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;-><init>([B)V

    new-instance v13, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;

    invoke-virtual {v11, v7}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->read(I)[B

    move-result-object v14

    invoke-direct {v13, v14}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;-><init>([B)V

    invoke-virtual {v11}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->end()V

    new-instance v11, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;

    invoke-virtual {v13, v7}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->read(I)[B

    move-result-object v7

    invoke-direct {v11, v7}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;-><init>([B)V

    invoke-virtual {v11, v8}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->read(I)[B

    invoke-virtual {v11, v8}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->read(I)[B

    move-result-object v7

    invoke-virtual {v11}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->end()V

    invoke-static {v12, v7}, Ljava/util/Arrays;->equals([B[B)Z

    move-result v7

    if-eqz v7, :cond_136

    goto :goto_13c

    :cond_136
    new-instance v0, Ljava/security/GeneralSecurityException;

    invoke-direct {v0}, Ljava/security/GeneralSecurityException;-><init>()V

    throw v0

    :cond_13c
    :goto_13c
    const/16 v7, 0xa1

    invoke-virtual {v1, v7}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->has(I)Z

    move-result v8

    if-eqz v8, :cond_158

    new-instance v8, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;

    invoke-virtual {v1, v7}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->read(I)[B

    move-result-object v7

    invoke-direct {v8, v7}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;-><init>([B)V

    const/4 v7, 0x3

    invoke-virtual {v8, v7}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->read(I)[B

    move-result-object v7

    invoke-virtual {v8}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->end()V

    invoke-static {v7, v9}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation;->verifyPoint([BLjava/security/interfaces/ECPublicKey;)V

    :cond_158
    invoke-virtual {v1}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->end()V

    new-instance v1, Ljava/security/spec/ECPrivateKeySpec;

    invoke-interface {v9}, Ljava/security/interfaces/ECPublicKey;->getParams()Ljava/security/spec/ECParameterSpec;

    move-result-object v7

    invoke-direct {v1, v10, v7}, Ljava/security/spec/ECPrivateKeySpec;-><init>(Ljava/math/BigInteger;Ljava/security/spec/ECParameterSpec;)V

    invoke-virtual {v0, v1}, Ljava/security/KeyFactory;->generatePrivate(Ljava/security/spec/KeySpec;)Ljava/security/PrivateKey;

    move-result-object v0

    :goto_168
    const/16 v1, 0x20

    new-array v1, v1, [B

    new-instance v7, Ljava/security/SecureRandom;

    invoke-direct {v7}, Ljava/security/SecureRandom;-><init>()V

    invoke-virtual {v7, v1}, Ljava/security/SecureRandom;->nextBytes([B)V

    nop

    invoke-virtual {v3, v4}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v3

    if-nez v3, :cond_1a5

    instance-of v3, v6, Ljava/security/interfaces/ECPublicKey;

    const/16 v4, 0x100

    if-eqz v3, :cond_195

    move-object v3, v6

    check-cast v3, Ljava/security/interfaces/ECPublicKey;

    invoke-interface {v3}, Ljava/security/interfaces/ECPublicKey;->getParams()Ljava/security/spec/ECParameterSpec;

    move-result-object v3

    invoke-virtual {v3}, Ljava/security/spec/ECParameterSpec;->getCurve()Ljava/security/spec/EllipticCurve;

    move-result-object v3

    invoke-virtual {v3}, Ljava/security/spec/EllipticCurve;->getField()Ljava/security/spec/ECField;

    move-result-object v3

    invoke-interface {v3}, Ljava/security/spec/ECField;->getFieldSize()I

    move-result v3

    goto :goto_196

    :cond_195
    move v3, v4

    :goto_196
    const/16 v7, 0x180

    if-le v3, v7, :cond_19d

    const-string v3, "SHA512withECDSA"

    goto :goto_1a4

    :cond_19d
    if-le v3, v4, :cond_1a2

    const-string v3, "SHA384withECDSA"

    goto :goto_1a4

    :cond_1a2
    const-string v3, "SHA256withECDSA"

    :goto_1a4
    goto :goto_1a7

    :cond_1a5
    const-string v3, "SHA256withRSA"

    :goto_1a7
    invoke-static {v3}, Ljava/security/Signature;->getInstance(Ljava/lang/String;)Ljava/security/Signature;

    move-result-object v3

    invoke-virtual {v3, v0}, Ljava/security/Signature;->initSign(Ljava/security/PrivateKey;)V

    invoke-virtual {v3, v1}, Ljava/security/Signature;->update([B)V

    invoke-virtual {v3}, Ljava/security/Signature;->sign()[B

    move-result-object v4

    invoke-virtual {v3, v6}, Ljava/security/Signature;->initVerify(Ljava/security/PublicKey;)V

    invoke-virtual {v3, v1}, Ljava/security/Signature;->update([B)V

    invoke-virtual {v3, v4}, Ljava/security/Signature;->verify([B)Z

    move-result v1

    if-eqz v1, :cond_218

    invoke-interface {v2}, Ljava/util/List;->iterator()Ljava/util/Iterator;

    move-result-object v1

    :goto_1c5
    invoke-interface {v1}, Ljava/util/Iterator;->hasNext()Z

    move-result v3

    if-eqz v3, :cond_1d5

    invoke-interface {v1}, Ljava/util/Iterator;->next()Ljava/lang/Object;

    move-result-object v3

    check-cast v3, Ljava/security/cert/X509Certificate;

    invoke-virtual {v3}, Ljava/security/cert/X509Certificate;->checkValidity()V

    goto :goto_1c5

    :cond_1d5
    nop

    :goto_1d6
    add-int/lit8 v1, v5, 0x1

    invoke-interface {v2}, Ljava/util/List;->size()I

    move-result v3

    if-ge v1, v3, :cond_213

    invoke-interface {v2, v5}, Ljava/util/List;->get(I)Ljava/lang/Object;

    move-result-object v3

    check-cast v3, Ljava/security/cert/X509Certificate;

    invoke-virtual {v3}, Ljava/security/cert/X509Certificate;->getIssuerX500Principal()Ljavax/security/auth/x500/X500Principal;

    move-result-object v3

    invoke-interface {v2, v1}, Ljava/util/List;->get(I)Ljava/lang/Object;

    move-result-object v4

    check-cast v4, Ljava/security/cert/X509Certificate;

    invoke-virtual {v4}, Ljava/security/cert/X509Certificate;->getSubjectX500Principal()Ljavax/security/auth/x500/X500Principal;

    move-result-object v4

    invoke-virtual {v3, v4}, Ljavax/security/auth/x500/X500Principal;->equals(Ljava/lang/Object;)Z

    move-result v3

    if-eqz v3, :cond_20d

    invoke-interface {v2, v5}, Ljava/util/List;->get(I)Ljava/lang/Object;

    move-result-object v3

    check-cast v3, Ljava/security/cert/X509Certificate;

    invoke-interface {v2, v1}, Ljava/util/List;->get(I)Ljava/lang/Object;

    move-result-object v4

    check-cast v4, Ljava/security/cert/X509Certificate;

    invoke-virtual {v4}, Ljava/security/cert/X509Certificate;->getPublicKey()Ljava/security/PublicKey;

    move-result-object v4

    invoke-virtual {v3, v4}, Ljava/security/cert/X509Certificate;->verify(Ljava/security/PublicKey;)V

    move v5, v1

    goto :goto_1d6

    :cond_20d
    new-instance v0, Ljava/security/GeneralSecurityException;

    invoke-direct {v0}, Ljava/security/GeneralSecurityException;-><init>()V

    throw v0

    :cond_213
    invoke-interface {v0}, Ljava/security/PrivateKey;->getEncoded()[B

    move-result-object v0

    return-object v0

    :cond_218
    new-instance v0, Ljava/security/GeneralSecurityException;

    invoke-direct {v0}, Ljava/security/GeneralSecurityException;-><init>()V

    throw v0

    :cond_21e
    new-instance v0, Ljava/security/GeneralSecurityException;

    invoke-direct {v0}, Ljava/security/GeneralSecurityException;-><init>()V

    throw v0

    :cond_224
    new-instance v0, Ljava/security/GeneralSecurityException;

    invoke-direct {v0}, Ljava/security/GeneralSecurityException;-><init>()V

    throw v0

    :cond_22a
    new-instance v0, Ljava/security/GeneralSecurityException;

    invoke-direct {v0}, Ljava/security/GeneralSecurityException;-><init>()V

    throw v0
.end method

.method private static verifyPoint([BLjava/security/interfaces/ECPublicKey;)V
    .locals 7
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Ljava/security/GeneralSecurityException;
        }
    .end annotation

    invoke-interface {p1}, Ljava/security/interfaces/ECPublicKey;->getParams()Ljava/security/spec/ECParameterSpec;

    move-result-object v0

    invoke-virtual {v0}, Ljava/security/spec/ECParameterSpec;->getCurve()Ljava/security/spec/EllipticCurve;

    move-result-object v0

    invoke-virtual {v0}, Ljava/security/spec/EllipticCurve;->getField()Ljava/security/spec/ECField;

    move-result-object v0

    invoke-interface {v0}, Ljava/security/spec/ECField;->getFieldSize()I

    move-result v0

    add-int/lit8 v0, v0, 0x7

    div-int/lit8 v0, v0, 0x8

    array-length v1, p0

    const/4 v2, 0x2

    if-lt v1, v2, :cond_a0

    const/4 v1, 0x0

    aget-byte v3, p0, v1

    if-nez v3, :cond_a0

    const/4 v3, 0x1

    aget-byte v4, p0, v3

    and-int/lit16 v4, v4, 0xff

    const/4 v5, 0x4

    if-ne v4, v5, :cond_62

    array-length v5, p0

    mul-int/lit8 v6, v0, 0x2

    add-int/2addr v6, v2

    if-ne v5, v6, :cond_62

    new-instance v1, Ljava/math/BigInteger;

    add-int/2addr v0, v2

    invoke-static {p0, v2, v0}, Ljava/util/Arrays;->copyOfRange([BII)[B

    move-result-object v2

    invoke-direct {v1, v3, v2}, Ljava/math/BigInteger;-><init>(I[B)V

    invoke-interface {p1}, Ljava/security/interfaces/ECPublicKey;->getW()Ljava/security/spec/ECPoint;

    move-result-object v2

    invoke-virtual {v2}, Ljava/security/spec/ECPoint;->getAffineX()Ljava/math/BigInteger;

    move-result-object v2

    invoke-virtual {v1, v2}, Ljava/math/BigInteger;->equals(Ljava/lang/Object;)Z

    move-result v1

    if-eqz v1, :cond_5c

    new-instance v1, Ljava/math/BigInteger;

    array-length v2, p0

    invoke-static {p0, v0, v2}, Ljava/util/Arrays;->copyOfRange([BII)[B

    move-result-object p0

    invoke-direct {v1, v3, p0}, Ljava/math/BigInteger;-><init>(I[B)V

    invoke-interface {p1}, Ljava/security/interfaces/ECPublicKey;->getW()Ljava/security/spec/ECPoint;

    move-result-object p0

    invoke-virtual {p0}, Ljava/security/spec/ECPoint;->getAffineY()Ljava/math/BigInteger;

    move-result-object p0

    invoke-virtual {v1, p0}, Ljava/math/BigInteger;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_5c

    goto :goto_93

    :cond_5c
    new-instance p0, Ljava/security/GeneralSecurityException;

    invoke-direct {p0}, Ljava/security/GeneralSecurityException;-><init>()V

    throw p0

    :cond_62
    if-eq v4, v2, :cond_67

    const/4 v5, 0x3

    if-ne v4, v5, :cond_9a

    :cond_67
    array-length v5, p0

    add-int/2addr v0, v2

    if-ne v5, v0, :cond_9a

    new-instance v0, Ljava/math/BigInteger;

    array-length v5, p0

    invoke-static {p0, v2, v5}, Ljava/util/Arrays;->copyOfRange([BII)[B

    move-result-object p0

    invoke-direct {v0, v3, p0}, Ljava/math/BigInteger;-><init>(I[B)V

    invoke-interface {p1}, Ljava/security/interfaces/ECPublicKey;->getW()Ljava/security/spec/ECPoint;

    move-result-object p0

    invoke-virtual {p0}, Ljava/security/spec/ECPoint;->getAffineX()Ljava/math/BigInteger;

    move-result-object p0

    invoke-virtual {v0, p0}, Ljava/math/BigInteger;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_94

    and-int/lit8 p0, v4, 0x1

    invoke-interface {p1}, Ljava/security/interfaces/ECPublicKey;->getW()Ljava/security/spec/ECPoint;

    move-result-object p1

    invoke-virtual {p1}, Ljava/security/spec/ECPoint;->getAffineY()Ljava/math/BigInteger;

    move-result-object p1

    invoke-virtual {p1, v1}, Ljava/math/BigInteger;->testBit(I)Z

    move-result p1

    if-ne p0, p1, :cond_94

    :goto_93
    return-void

    :cond_94
    new-instance p0, Ljava/security/GeneralSecurityException;

    invoke-direct {p0}, Ljava/security/GeneralSecurityException;-><init>()V

    throw p0

    :cond_9a
    new-instance p0, Ljava/security/GeneralSecurityException;

    invoke-direct {p0}, Ljava/security/GeneralSecurityException;-><init>()V

    throw p0

    :cond_a0
    new-instance p0, Ljava/security/GeneralSecurityException;

    invoke-direct {p0}, Ljava/security/GeneralSecurityException;-><init>()V

    throw p0
.end method
