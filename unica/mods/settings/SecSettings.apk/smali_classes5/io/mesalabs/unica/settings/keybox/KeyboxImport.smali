.class public final Lio/mesalabs/unica/settings/keybox/KeyboxImport;
.super Ljava/lang/Object;
.source "KeyboxImport.java"


# annotations
.annotation system Ldalvik/annotation/MemberClasses;
    value = {
        Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;
    }
.end annotation


# static fields
.field public static final LIMIT:I = 0x20000


# direct methods
.method private constructor <init>()V
    .locals 0

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    return-void
.end method

.method public static decode([B)Ljava/lang/String;
    .locals 6

    array-length v0, p0

    const/4 v1, -0x2

    const/4 v2, -0x1

    const/4 v3, 0x0

    const/4 v4, 0x1

    const/4 v5, 0x2

    if-lt v0, v5, :cond_1a

    aget-byte v0, p0, v3

    if-ne v0, v2, :cond_1a

    aget-byte v0, p0, v4

    if-ne v0, v1, :cond_1a

    new-instance v0, Ljava/lang/String;

    array-length v1, p0

    sub-int/2addr v1, v5

    sget-object v2, Ljava/nio/charset/StandardCharsets;->UTF_16LE:Ljava/nio/charset/Charset;

    invoke-direct {v0, p0, v5, v1, v2}, Ljava/lang/String;-><init>([BIILjava/nio/charset/Charset;)V

    return-object v0

    :cond_1a
    array-length v0, p0

    if-lt v0, v5, :cond_2f

    aget-byte v0, p0, v3

    if-ne v0, v1, :cond_2f

    aget-byte v0, p0, v4

    if-ne v0, v2, :cond_2f

    new-instance v0, Ljava/lang/String;

    array-length v1, p0

    sub-int/2addr v1, v5

    sget-object v2, Ljava/nio/charset/StandardCharsets;->UTF_16BE:Ljava/nio/charset/Charset;

    invoke-direct {v0, p0, v5, v1, v2}, Ljava/lang/String;-><init>([BIILjava/nio/charset/Charset;)V

    return-object v0

    :cond_2f
    new-instance v0, Ljava/lang/String;

    sget-object v1, Ljava/nio/charset/StandardCharsets;->UTF_8:Ljava/nio/charset/Charset;

    invoke-direct {v0, p0, v1}, Ljava/lang/String;-><init>([BLjava/nio/charset/Charset;)V

    const-string p0, "\ufeff"

    invoke-virtual {v0, p0}, Ljava/lang/String;->startsWith(Ljava/lang/String;)Z

    move-result p0

    if-eqz p0, :cond_42

    invoke-virtual {v0, v4}, Ljava/lang/String;->substring(I)Ljava/lang/String;

    move-result-object v0

    :cond_42
    return-object v0
.end method

.method private static der(Ljava/lang/String;Ljava/lang/String;)[B
    .locals 5
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;
        }
    .end annotation

    invoke-virtual {p0}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object p0

    const-string v0, "-----"

    invoke-virtual {p0, v0}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v1

    const-string v2, "K15"

    if-eqz v1, :cond_62

    new-instance v1, Ljava/lang/StringBuilder;

    invoke-direct {v1}, Ljava/lang/StringBuilder;-><init>()V

    const-string v3, "-----BEGIN "

    invoke-virtual {v1, v3}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    invoke-virtual {v1, p1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    invoke-virtual {v1, v0}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    invoke-virtual {v1}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v1

    new-instance v3, Ljava/lang/StringBuilder;

    invoke-direct {v3}, Ljava/lang/StringBuilder;-><init>()V

    const-string v4, "-----END "

    invoke-virtual {v3, v4}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v3

    invoke-virtual {v3, p1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object p1

    invoke-virtual {p1, v0}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object p1

    invoke-virtual {p1}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object p1

    invoke-virtual {p0, v1}, Ljava/lang/String;->startsWith(Ljava/lang/String;)Z

    move-result v0

    if-eqz v0, :cond_5a

    invoke-virtual {p0, p1}, Ljava/lang/String;->endsWith(Ljava/lang/String;)Z

    move-result v0

    if-eqz v0, :cond_5a

    invoke-virtual {v1}, Ljava/lang/String;->length()I

    move-result v0

    invoke-virtual {p0}, Ljava/lang/String;->length()I

    move-result v1

    invoke-virtual {p1}, Ljava/lang/String;->length()I

    move-result p1

    sub-int/2addr v1, p1

    invoke-virtual {p0, v0, v1}, Ljava/lang/String;->substring(II)Ljava/lang/String;

    move-result-object p0

    goto :goto_62

    :cond_5a
    new-instance p0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string p1, "Mismatched PEM headers"

    invoke-direct {p0, v2, p1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw p0

    :cond_62
    :goto_62
    const-string p1, "\\s"

    const-string v0, ""

    invoke-virtual {p0, p1, v0}, Ljava/lang/String;->replaceAll(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object p0

    :try_start_6a
    invoke-static {}, Ljava/util/Base64;->getDecoder()Ljava/util/Base64$Decoder;

    move-result-object p1

    invoke-virtual {p1, p0}, Ljava/util/Base64$Decoder;->decode(Ljava/lang/String;)[B

    move-result-object p0

    array-length p1, p0

    const/16 v0, 0x10

    if-lt p1, v0, :cond_7f

    const/4 p1, 0x0

    aget-byte p1, p0, p1

    const/16 v0, 0x30

    if-ne p1, v0, :cond_7f

    return-object p0

    :cond_7f
    new-instance p0, Ljava/lang/IllegalArgumentException;

    invoke-direct {p0}, Ljava/lang/IllegalArgumentException;-><init>()V

    throw p0
    :try_end_85
    .catch Ljava/lang/Exception; {:try_start_6a .. :try_end_85} :catch_85

    :catch_85
    move-exception p0

    new-instance p0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string p1, "Invalid PEM or Base64 DER encoding"

    invoke-direct {p0, v2, p1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw p0
.end method

.method public static normalize(Ljava/lang/String;Z)Ljava/lang/String;
    .locals 31
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Ljava/lang/Exception;
        }
    .end annotation

    move-object/from16 v0, p0

    const-string v1, "K01"

    if-eqz v0, :cond_443

    sget-object v2, Ljava/nio/charset/StandardCharsets;->UTF_8:Ljava/nio/charset/Charset;

    invoke-virtual {v0, v2}, Ljava/lang/String;->getBytes(Ljava/nio/charset/Charset;)[B

    move-result-object v2

    array-length v2, v2

    const/high16 v3, 0x20000

    if-gt v2, v3, :cond_443

    sget-object v2, Ljava/util/Locale;->ROOT:Ljava/util/Locale;

    invoke-virtual {v0, v2}, Ljava/lang/String;->toUpperCase(Ljava/util/Locale;)Ljava/lang/String;

    move-result-object v2

    const-string v4, "<!DOCTYPE"

    invoke-virtual {v2, v4}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v4

    if-nez v4, :cond_439

    const-string v4, "<!ENTITY"

    invoke-virtual {v2, v4}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v2

    if-nez v2, :cond_439

    :try_start_27
    invoke-static {}, Lorg/xmlpull/v1/XmlPullParserFactory;->newInstance()Lorg/xmlpull/v1/XmlPullParserFactory;

    move-result-object v2

    const/4 v4, 0x1

    invoke-virtual {v2, v4}, Lorg/xmlpull/v1/XmlPullParserFactory;->setNamespaceAware(Z)V

    invoke-virtual {v2}, Lorg/xmlpull/v1/XmlPullParserFactory;->newPullParser()Lorg/xmlpull/v1/XmlPullParser;

    move-result-object v2

    new-instance v5, Ljava/io/StringReader;

    invoke-direct {v5, v0}, Ljava/io/StringReader;-><init>(Ljava/lang/String;)V

    invoke-interface {v2, v5}, Lorg/xmlpull/v1/XmlPullParser;->setInput(Ljava/io/Reader;)V

    nop

    nop

    nop

    nop

    new-instance v0, Ljava/util/ArrayList;

    invoke-direct {v0}, Ljava/util/ArrayList;-><init>()V

    new-instance v5, Ljava/util/HashSet;

    invoke-direct {v5}, Ljava/util/HashSet;-><init>()V

    new-instance v6, Ljava/util/ArrayDeque;

    invoke-direct {v6}, Ljava/util/ArrayDeque;-><init>()V

    nop

    nop

    nop

    new-instance v7, Ljava/lang/StringBuilder;

    const-string v8, "<AndroidAttestation><NumberOfKeyboxes>1</NumberOfKeyboxes><Keybox DeviceID=\"local\">"

    invoke-direct {v7, v8}, Ljava/lang/StringBuilder;-><init>(Ljava/lang/String;)V

    invoke-interface {v2}, Lorg/xmlpull/v1/XmlPullParser;->getEventType()I

    move-result v8
    :try_end_5c
    .catch Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid; {:try_start_27 .. :try_end_5c} :catch_437
    .catch Ljava/lang/Exception; {:try_start_27 .. :try_end_5c} :catch_42c

    const/4 v12, 0x0

    const/4 v13, -0x1

    const/4 v14, 0x0

    const/4 v15, 0x0

    const/16 v16, 0x0

    const/16 v17, 0x0

    const/16 v18, -0x1

    :goto_66
    const-string v3, "K13"

    if-eq v8, v4, :cond_3e0

    :try_start_6a
    invoke-interface {v2}, Lorg/xmlpull/v1/XmlPullParser;->getDepth()I

    move-result v10
    :try_end_6e
    .catch Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid; {:try_start_6a .. :try_end_6e} :catch_437
    .catch Ljava/lang/Exception; {:try_start_6a .. :try_end_6e} :catch_42c

    const/16 v4, 0xc

    if-gt v10, v4, :cond_3d6

    const/4 v4, 0x4

    if-ne v8, v4, :cond_7e

    move-object/from16 v25, v1

    move-object/from16 v29, v2

    move-object/from16 v30, v5

    move-object v4, v7

    goto/16 :goto_3c6

    :cond_7e
    const-string v4, "EC PRIVATE KEY"

    const-string v10, "RSA PRIVATE KEY"

    const-string v11, "BEGIN EC PRIVATE KEY"

    const-string v9, "BEGIN RSA PRIVATE KEY"

    const-string v20, "X.509"

    move-object/from16 v21, v4

    const-string v4, "Key"

    move-object/from16 v22, v10

    const-string v10, "CertificateChain"

    move-object/from16 v23, v14

    const-string v14, "PRIVATE KEY"

    move/from16 v24, v15

    const-string v15, "CERTIFICATE"

    move-object/from16 v25, v1

    const-string v1, "K12"

    move/from16 v26, v12

    const-string v12, "K17"

    move-object/from16 v27, v7

    const/4 v7, 0x2

    if-ne v8, v7, :cond_2b9

    :try_start_a5
    invoke-interface {v2}, Lorg/xmlpull/v1/XmlPullParser;->getName()Ljava/lang/String;

    move-result-object v7

    invoke-interface {v6}, Ljava/util/Deque;->peek()Ljava/lang/Object;

    move-result-object v19

    move-object/from16 v28, v14

    move-object/from16 v14, v19

    check-cast v14, Ljava/lang/String;

    invoke-interface {v2}, Lorg/xmlpull/v1/XmlPullParser;->getNamespace()Ljava/lang/String;

    move-result-object v19

    if-eqz v19, :cond_cc

    invoke-interface {v2}, Lorg/xmlpull/v1/XmlPullParser;->getNamespace()Ljava/lang/String;

    move-result-object v19

    invoke-virtual/range {v19 .. v19}, Ljava/lang/String;->isEmpty()Z

    move-result v19

    if-eqz v19, :cond_c4

    goto :goto_cc

    :cond_c4
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "XML namespaces are unsupported"

    invoke-direct {v0, v12, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_cc
    :goto_cc
    if-nez v14, :cond_e5

    if-nez v24, :cond_db

    const-string v14, "AndroidAttestation"

    invoke-virtual {v14, v7}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v14

    if-eqz v14, :cond_db

    const/16 v24, 0x1

    goto :goto_eb

    :cond_db
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "K04"

    const-string v2, "Not an AndroidAttestation XML"

    invoke-direct {v0, v1, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_e5
    invoke-static {v7, v14}, Lio/mesalabs/unica/settings/keybox/KeyboxImport;->validParent(Ljava/lang/String;Ljava/lang/String;)Z

    move-result v14

    if-eqz v14, :cond_2b1

    :goto_eb
    invoke-interface {v6, v7}, Ljava/util/Deque;->push(Ljava/lang/Object;)V

    const-string v14, "NumberOfKeyboxes"

    invoke-virtual {v14, v7}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v14

    if-eqz v14, :cond_11e

    const/4 v14, -0x1

    if-ne v13, v14, :cond_116

    if-nez v26, :cond_116

    invoke-interface {v2}, Lorg/xmlpull/v1/XmlPullParser;->nextText()Ljava/lang/String;

    move-result-object v13

    invoke-virtual {v13}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object v13

    invoke-static {v13}, Ljava/lang/Integer;->parseInt(Ljava/lang/String;)I

    move-result v13

    const/4 v14, 0x1

    if-ne v13, v14, :cond_10e

    invoke-interface {v6}, Ljava/util/Deque;->pop()Ljava/lang/Object;

    goto :goto_11e

    :cond_10e
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "Single keybox required"

    invoke-direct {v0, v3, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_116
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "Duplicate or misplaced NumberOfKeyboxes"

    invoke-direct {v0, v12, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_11e
    :goto_11e
    const-string v3, "Keybox"

    invoke-virtual {v3, v7}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v3

    if-eqz v3, :cond_136

    add-int/lit8 v3, v26, 0x1

    const/4 v14, 0x1

    if-gt v3, v14, :cond_12c

    goto :goto_138

    :cond_12c
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "K05"

    const-string v2, "Multiple keyboxes are unsupported"

    invoke-direct {v0, v1, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_136
    move/from16 v3, v26

    :goto_138
    invoke-virtual {v4, v7}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v14

    if-eqz v14, :cond_1a6

    const/4 v14, 0x1

    if-ne v3, v14, :cond_19c

    if-nez v23, :cond_19c

    const-string v14, "algorithm"

    move/from16 v19, v3

    const/4 v3, 0x0

    invoke-interface {v2, v3, v14}, Lorg/xmlpull/v1/XmlPullParser;->getAttributeValue(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v14

    if-nez v14, :cond_151

    const-string v14, ""

    goto :goto_15b

    :cond_151
    invoke-virtual {v14}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object v14

    sget-object v3, Ljava/util/Locale;->ROOT:Ljava/util/Locale;

    invoke-virtual {v14, v3}, Ljava/lang/String;->toLowerCase(Ljava/util/Locale;)Ljava/lang/String;

    move-result-object v14

    :goto_15b
    const-string v3, "ec"

    invoke-virtual {v3, v14}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v3
    :try_end_161
    .catch Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid; {:try_start_a5 .. :try_end_161} :catch_437
    .catch Ljava/lang/Exception; {:try_start_a5 .. :try_end_161} :catch_42c

    move-object/from16 v29, v2

    const-string v2, "ecdsa"

    if-eqz v3, :cond_168

    move-object v14, v2

    :cond_168
    :try_start_168
    const-string v3, "rsa"

    invoke-virtual {v3, v14}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v3

    if-nez v3, :cond_181

    invoke-virtual {v2, v14}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v2

    if-eqz v2, :cond_177

    goto :goto_181

    :cond_177
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "K07"

    const-string v2, "Only RSA and ECDSA are supported"

    invoke-direct {v0, v1, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_181
    :goto_181
    invoke-interface {v5, v14}, Ljava/util/Set;->add(Ljava/lang/Object;)Z

    move-result v2

    if-eqz v2, :cond_192

    nop

    invoke-interface {v0}, Ljava/util/List;->clear()V

    nop

    const/4 v2, -0x1

    const/16 v16, 0x0

    const/16 v17, 0x0

    goto :goto_1ae

    :cond_192
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "K08"

    const-string v2, "Duplicate algorithm"

    invoke-direct {v0, v1, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_19c
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "K06"

    const-string v2, "Invalid Key position"

    invoke-direct {v0, v1, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_1a6
    move-object/from16 v29, v2

    move/from16 v19, v3

    move/from16 v2, v18

    move-object/from16 v14, v23

    :goto_1ae
    const-string v3, "PrivateKey"

    invoke-virtual {v3, v7}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v3

    if-eqz v3, :cond_204

    if-eqz v14, :cond_1fa

    if-nez v16, :cond_1fa

    if-nez v17, :cond_1fa

    invoke-interface/range {v29 .. v29}, Lorg/xmlpull/v1/XmlPullParser;->nextText()Ljava/lang/String;

    move-result-object v3

    invoke-virtual {v3}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object v3

    move-object/from16 v30, v5

    const-string v5, "ENCRYPTED"

    invoke-virtual {v3, v5}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v5

    if-nez v5, :cond_1f0

    invoke-virtual {v3, v9}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v5

    if-eqz v5, :cond_1d7

    move-object/from16 v5, v22

    goto :goto_1e2

    :cond_1d7
    invoke-virtual {v3, v11}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v5

    if-eqz v5, :cond_1e0

    move-object/from16 v5, v21

    goto :goto_1e2

    :cond_1e0
    move-object/from16 v5, v28

    :goto_1e2
    invoke-static {v3, v5}, Lio/mesalabs/unica/settings/keybox/KeyboxImport;->der(Ljava/lang/String;Ljava/lang/String;)[B

    move-result-object v3

    invoke-static {v5, v3}, Lio/mesalabs/unica/settings/keybox/KeyboxImport;->pem(Ljava/lang/String;[B)Ljava/lang/String;

    move-result-object v3

    invoke-interface {v6}, Ljava/util/Deque;->pop()Ljava/lang/Object;

    move-object/from16 v16, v3

    goto :goto_206

    :cond_1f0
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "K10"

    const-string v2, "Encrypted private keys are unsupported"

    invoke-direct {v0, v1, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_1fa
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "K09"

    const-string v2, "Invalid PrivateKey position or count"

    invoke-direct {v0, v1, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_204
    move-object/from16 v30, v5

    :goto_206
    invoke-virtual {v10, v7}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v3

    if-eqz v3, :cond_21b

    if-nez v17, :cond_213

    if-eqz v16, :cond_213

    const/16 v17, 0x1

    goto :goto_21b

    :cond_213
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "Invalid CertificateChain position"

    invoke-direct {v0, v12, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_21b
    :goto_21b
    const-string v3, "NumberOfCertificates"

    invoke-virtual {v3, v7}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v3

    if-eqz v3, :cond_253

    const/4 v3, -0x1

    if-ne v2, v3, :cond_24b

    invoke-interface {v0}, Ljava/util/List;->isEmpty()Z

    move-result v2

    if-eqz v2, :cond_24b

    invoke-interface/range {v29 .. v29}, Lorg/xmlpull/v1/XmlPullParser;->nextText()Ljava/lang/String;

    move-result-object v2

    invoke-virtual {v2}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object v2

    invoke-static {v2}, Ljava/lang/Integer;->parseInt(Ljava/lang/String;)I

    move-result v2

    invoke-interface {v6}, Ljava/util/Deque;->pop()Ljava/lang/Object;

    const/4 v3, 0x1

    if-lt v2, v3, :cond_243

    const/16 v3, 0x9

    if-gt v2, v3, :cond_243

    goto :goto_253

    :cond_243
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v2, "1 to 9 certificates required"

    invoke-direct {v0, v1, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_24b
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "Duplicate or misplaced NumberOfCertificates"

    invoke-direct {v0, v12, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_253
    :goto_253
    const-string v3, "Certificate"

    invoke-virtual {v3, v7}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v3

    if-eqz v3, :cond_2ab

    if-eqz v14, :cond_2a1

    invoke-interface/range {v29 .. v29}, Lorg/xmlpull/v1/XmlPullParser;->nextText()Ljava/lang/String;

    move-result-object v3

    invoke-static {v3, v15}, Lio/mesalabs/unica/settings/keybox/KeyboxImport;->der(Ljava/lang/String;Ljava/lang/String;)[B

    move-result-object v3

    invoke-interface {v6}, Ljava/util/Deque;->pop()Ljava/lang/Object;

    new-instance v5, Ljava/io/ByteArrayInputStream;

    invoke-direct {v5, v3}, Ljava/io/ByteArrayInputStream;-><init>([B)V

    invoke-static/range {v20 .. v20}, Ljava/security/cert/CertificateFactory;->getInstance(Ljava/lang/String;)Ljava/security/cert/CertificateFactory;

    move-result-object v3

    invoke-virtual {v3, v5}, Ljava/security/cert/CertificateFactory;->generateCertificate(Ljava/io/InputStream;)Ljava/security/cert/Certificate;

    move-result-object v3

    invoke-virtual {v5}, Ljava/io/ByteArrayInputStream;->available()I

    move-result v5

    if-nez v5, :cond_297

    invoke-virtual {v3}, Ljava/security/cert/Certificate;->getEncoded()[B

    move-result-object v3

    invoke-static {v15, v3}, Lio/mesalabs/unica/settings/keybox/KeyboxImport;->pem(Ljava/lang/String;[B)Ljava/lang/String;

    move-result-object v3

    invoke-interface {v0, v3}, Ljava/util/List;->add(Ljava/lang/Object;)Z

    invoke-interface {v0}, Ljava/util/List;->size()I

    move-result v3

    const/16 v5, 0x9

    if-gt v3, v5, :cond_28f

    goto :goto_2ab

    :cond_28f
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v2, "1 to 9 certificates required"

    invoke-direct {v0, v1, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_297
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "K15"

    const-string v2, "Trailing bytes after certificate"

    invoke-direct {v0, v1, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_2a1
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "K11"

    const-string v2, "Certificate outside Key"

    invoke-direct {v0, v1, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_2ab
    :goto_2ab
    move v3, v2

    move/from16 v26, v19

    move-object/from16 v2, v16

    goto :goto_2c5

    :cond_2b1
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "Invalid XML element nesting"

    invoke-direct {v0, v12, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_2b9
    move-object/from16 v29, v2

    move-object/from16 v30, v5

    move-object/from16 v28, v14

    move/from16 v3, v18

    move-object/from16 v14, v23

    move-object/from16 v2, v16

    :goto_2c5
    const/4 v5, 0x3

    if-ne v8, v5, :cond_2e4

    invoke-interface/range {v29 .. v29}, Lorg/xmlpull/v1/XmlPullParser;->getName()Ljava/lang/String;

    move-result-object v7

    invoke-virtual {v10, v7}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v7

    if-eqz v7, :cond_2e4

    const/4 v7, -0x1

    if-eq v3, v7, :cond_2e4

    invoke-interface {v0}, Ljava/util/List;->size()I

    move-result v7

    if-ne v3, v7, :cond_2dc

    goto :goto_2e4

    :cond_2dc
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "Certificate count mismatch"

    invoke-direct {v0, v12, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_2e4
    :goto_2e4
    if-ne v8, v5, :cond_3b7

    invoke-interface/range {v29 .. v29}, Lorg/xmlpull/v1/XmlPullParser;->getName()Ljava/lang/String;

    move-result-object v7

    invoke-virtual {v4, v7}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v4

    if-eqz v4, :cond_3b7

    if-eqz v2, :cond_3af

    invoke-interface {v0}, Ljava/util/List;->isEmpty()Z

    move-result v4

    if-nez v4, :cond_3af

    invoke-interface {v0}, Ljava/util/List;->size()I

    move-result v4
    :try_end_2fc
    .catch Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid; {:try_start_168 .. :try_end_2fc} :catch_437
    .catch Ljava/lang/Exception; {:try_start_168 .. :try_end_2fc} :catch_42c

    const/16 v7, 0x9

    if-gt v4, v7, :cond_3af

    :try_start_300
    new-instance v1, Ljava/util/ArrayList;

    invoke-direct {v1}, Ljava/util/ArrayList;-><init>()V

    invoke-static/range {v20 .. v20}, Ljava/security/cert/CertificateFactory;->getInstance(Ljava/lang/String;)Ljava/security/cert/CertificateFactory;

    move-result-object v4

    invoke-interface {v0}, Ljava/util/List;->iterator()Ljava/util/Iterator;

    move-result-object v7

    :goto_30d
    invoke-interface {v7}, Ljava/util/Iterator;->hasNext()Z

    move-result v10

    if-eqz v10, :cond_32c

    invoke-interface {v7}, Ljava/util/Iterator;->next()Ljava/lang/Object;

    move-result-object v10

    check-cast v10, Ljava/lang/String;

    new-instance v12, Ljava/io/ByteArrayInputStream;

    invoke-static {v10, v15}, Lio/mesalabs/unica/settings/keybox/KeyboxImport;->der(Ljava/lang/String;Ljava/lang/String;)[B

    move-result-object v10

    invoke-direct {v12, v10}, Ljava/io/ByteArrayInputStream;-><init>([B)V

    invoke-virtual {v4, v12}, Ljava/security/cert/CertificateFactory;->generateCertificate(Ljava/io/InputStream;)Ljava/security/cert/Certificate;

    move-result-object v10

    check-cast v10, Ljava/security/cert/X509Certificate;

    invoke-interface {v1, v10}, Ljava/util/List;->add(Ljava/lang/Object;)Z

    goto :goto_30d

    :cond_32c
    invoke-virtual {v2, v9}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v4

    if-eqz v4, :cond_335

    move-object/from16 v4, v22

    goto :goto_340

    :cond_335
    invoke-virtual {v2, v11}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v4

    if-eqz v4, :cond_33e

    move-object/from16 v4, v21

    goto :goto_340

    :cond_33e
    move-object/from16 v4, v28

    :goto_340
    invoke-static {v2, v4}, Lio/mesalabs/unica/settings/keybox/KeyboxImport;->der(Ljava/lang/String;Ljava/lang/String;)[B

    move-result-object v2

    invoke-static {v14, v2, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation;->validate(Ljava/lang/String;[BLjava/util/List;)[B

    move-result-object v1

    move-object/from16 v2, v28

    invoke-static {v2, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport;->pem(Ljava/lang/String;[B)Ljava/lang/String;

    move-result-object v1
    :try_end_34e
    .catch Ljava/lang/Exception; {:try_start_300 .. :try_end_34e} :catch_3a1
    .catch Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid; {:try_start_300 .. :try_end_34e} :catch_437

    nop

    :try_start_34f
    const-string v2, "<Key algorithm=\""

    move-object/from16 v4, v27

    invoke-virtual {v4, v2}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v2

    invoke-virtual {v2, v14}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v2

    const-string v7, "\"><PrivateKey format=\"pem\">"

    invoke-virtual {v2, v7}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v2

    invoke-virtual {v2, v1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v2

    const-string v7, "</PrivateKey><CertificateChain><NumberOfCertificates>"

    invoke-virtual {v2, v7}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v2

    invoke-interface {v0}, Ljava/util/List;->size()I

    move-result v7

    invoke-virtual {v2, v7}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;

    move-result-object v2

    const-string v7, "</NumberOfCertificates>"

    invoke-virtual {v2, v7}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    invoke-interface {v0}, Ljava/util/List;->iterator()Ljava/util/Iterator;

    move-result-object v2

    :goto_37c
    invoke-interface {v2}, Ljava/util/Iterator;->hasNext()Z

    move-result v7

    if-eqz v7, :cond_398

    invoke-interface {v2}, Ljava/util/Iterator;->next()Ljava/lang/Object;

    move-result-object v7

    check-cast v7, Ljava/lang/String;

    const-string v9, "<Certificate format=\"pem\">"

    invoke-virtual {v4, v9}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v9

    invoke-virtual {v9, v7}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v7

    const-string v9, "</Certificate>"

    invoke-virtual {v7, v9}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    goto :goto_37c

    :cond_398
    const-string v2, "</CertificateChain></Key>"

    invoke-virtual {v4, v2}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-object/from16 v16, v1

    const/4 v14, 0x0

    goto :goto_3bb

    :catch_3a1
    move-exception v0

    new-instance v1, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v2, "K16"

    const-string v3, "Key/certificate cryptographic validation failed"

    invoke-direct {v1, v2, v3}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    invoke-virtual {v1, v0}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;->initCause(Ljava/lang/Throwable;)Ljava/lang/Throwable;

    throw v1

    :cond_3af
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v2, "Each key needs a private key and 1-9 certificates"

    invoke-direct {v0, v1, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_3b7
    move-object/from16 v4, v27

    move-object/from16 v16, v2

    :goto_3bb
    if-ne v8, v5, :cond_3c0

    invoke-interface {v6}, Ljava/util/Deque;->pop()Ljava/lang/Object;

    :cond_3c0
    move/from16 v18, v3

    move/from16 v15, v24

    move/from16 v12, v26

    :goto_3c6
    invoke-interface/range {v29 .. v29}, Lorg/xmlpull/v1/XmlPullParser;->next()I

    move-result v8

    move-object v7, v4

    move-object/from16 v1, v25

    move-object/from16 v2, v29

    move-object/from16 v5, v30

    const/high16 v3, 0x20000

    const/4 v4, 0x1

    goto/16 :goto_66

    :cond_3d6
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "K03"

    const-string v2, "XML nesting too deep"

    invoke-direct {v0, v1, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_3e0
    move-object/from16 v25, v1

    move-object/from16 v30, v5

    move-object v4, v7

    move/from16 v26, v12

    move-object/from16 v23, v14

    move/from16 v9, v26

    const/4 v14, 0x1

    if-ne v9, v14, :cond_424

    const/4 v7, -0x1

    if-eq v13, v7, :cond_3f3

    if-ne v13, v14, :cond_424

    :cond_3f3
    if-eqz p1, :cond_3fc

    invoke-interface/range {v30 .. v30}, Ljava/util/Set;->isEmpty()Z

    move-result v0

    if-nez v0, :cond_424

    goto :goto_403

    :cond_3fc
    invoke-interface/range {v30 .. v30}, Ljava/util/Set;->size()I

    move-result v0

    const/4 v7, 0x2

    if-ne v0, v7, :cond_424

    :goto_403
    if-nez v23, :cond_424

    const-string v0, "</Keybox></AndroidAttestation>"

    invoke-virtual {v4, v0}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    invoke-virtual {v4}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v0

    sget-object v1, Ljava/nio/charset/StandardCharsets;->UTF_8:Ljava/nio/charset/Charset;

    invoke-virtual {v0, v1}, Ljava/lang/String;->getBytes(Ljava/nio/charset/Charset;)[B

    move-result-object v1

    array-length v1, v1

    const/high16 v2, 0x20000

    if-gt v1, v2, :cond_41a

    return-object v0

    :cond_41a
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "Normalized keybox exceeds 128 KiB limit"

    move-object/from16 v2, v25

    invoke-direct {v0, v2, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_424
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "Valid single keybox required"

    invoke-direct {v0, v3, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0
    :try_end_42c
    .catch Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid; {:try_start_34f .. :try_end_42c} :catch_437
    .catch Ljava/lang/Exception; {:try_start_34f .. :try_end_42c} :catch_42c

    :catch_42c
    move-exception v0

    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "K14"

    const-string v2, "Malformed keybox XML or PEM encoding"

    invoke-direct {v0, v1, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :catch_437
    move-exception v0

    throw v0

    :cond_439
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "K02"

    const-string v2, "External XML declarations are disallowed"

    invoke-direct {v0, v1, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_443
    move-object v2, v1

    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "Keybox exceeds 128 KiB limit"

    invoke-direct {v0, v2, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0
.end method

.method private static pem(Ljava/lang/String;[B)Ljava/lang/String;
    .locals 3

    const/4 v0, 0x1

    new-array v0, v0, [B

    const/16 v1, 0xa

    const/4 v2, 0x0

    aput-byte v1, v0, v2

    const/16 v1, 0x40

    invoke-static {v1, v0}, Ljava/util/Base64;->getMimeEncoder(I[B)Ljava/util/Base64$Encoder;

    move-result-object v0

    invoke-virtual {v0, p1}, Ljava/util/Base64$Encoder;->encodeToString([B)Ljava/lang/String;

    move-result-object p1

    new-instance v0, Ljava/lang/StringBuilder;

    invoke-direct {v0}, Ljava/lang/StringBuilder;-><init>()V

    const-string v1, "\n-----BEGIN "

    invoke-virtual {v0, v1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v0

    invoke-virtual {v0, p0}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v0

    const-string v1, "-----\n"

    invoke-virtual {v0, v1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v0

    invoke-virtual {v0, p1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object p1

    const-string v0, "\n-----END "

    invoke-virtual {p1, v0}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object p1

    invoke-virtual {p1, p0}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object p0

    invoke-virtual {p0, v1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object p0

    invoke-virtual {p0}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object p0

    return-object p0
.end method

.method private static validParent(Ljava/lang/String;Ljava/lang/String;)Z
    .locals 4

    const-string v0, "AndroidAttestation"

    invoke-virtual {v0, p1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v0

    const-string v1, "Keybox"

    const/4 v2, 0x1

    const/4 v3, 0x0

    if-eqz v0, :cond_1d

    const-string p1, "NumberOfKeyboxes"

    invoke-virtual {p1, p0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p1

    if-nez p1, :cond_1c

    invoke-virtual {v1, p0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_1b

    goto :goto_1c

    :cond_1b
    move v2, v3

    :cond_1c
    :goto_1c
    return v2

    :cond_1d
    invoke-virtual {v1, p1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v0

    const-string v1, "Key"

    if-eqz v0, :cond_2a

    invoke-virtual {v1, p0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    return p0

    :cond_2a
    invoke-virtual {v1, p1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v0

    const-string v1, "CertificateChain"

    if-eqz v0, :cond_43

    const-string p1, "PrivateKey"

    invoke-virtual {p1, p0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p1

    if-nez p1, :cond_42

    invoke-virtual {v1, p0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_41

    goto :goto_42

    :cond_41
    move v2, v3

    :cond_42
    :goto_42
    return v2

    :cond_43
    invoke-virtual {v1, p1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p1

    if-eqz p1, :cond_5c

    const-string p1, "NumberOfCertificates"

    invoke-virtual {p1, p0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p1

    if-nez p1, :cond_5b

    const-string p1, "Certificate"

    invoke-virtual {p1, p0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_5a

    goto :goto_5b

    :cond_5a
    move v2, v3

    :cond_5b
    :goto_5b
    return v2

    :cond_5c
    return v3
.end method
