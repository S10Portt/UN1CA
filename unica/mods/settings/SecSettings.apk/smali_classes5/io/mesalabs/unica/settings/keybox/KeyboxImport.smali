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
.field private static final EC_PARAMS_PEM:Ljava/util/regex/Pattern;

.field public static final LIMIT:I = 0x20000

.field private static final XML_COMMENT:Ljava/util/regex/Pattern;


# direct methods
.method static constructor <clinit>()V
    .locals 2

    const-string v0, "<!--.*?-->"

    const/16 v1, 0x20

    invoke-static {v0, v1}, Ljava/util/regex/Pattern;->compile(Ljava/lang/String;I)Ljava/util/regex/Pattern;

    move-result-object v0

    sput-object v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport;->XML_COMMENT:Ljava/util/regex/Pattern;

    const-string v0, "-----BEGIN EC PARAMETERS-----[\\s\\S]*?-----END EC PARAMETERS-----"

    invoke-static {v0}, Ljava/util/regex/Pattern;->compile(Ljava/lang/String;)Ljava/util/regex/Pattern;

    move-result-object v0

    sput-object v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport;->EC_PARAMS_PEM:Ljava/util/regex/Pattern;

    return-void
.end method

.method private constructor <init>()V
    .locals 0

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    return-void
.end method

.method public static decode([B)Ljava/lang/String;
    .locals 7

    array-length v0, p0

    const/4 v1, -0x2

    const-string v2, "\ufeff"

    const/4 v3, -0x1

    const/4 v4, 0x0

    const/4 v5, 0x1

    const/4 v6, 0x2

    if-lt v0, v6, :cond_1c

    aget-byte v0, p0, v4

    if-ne v0, v3, :cond_1c

    aget-byte v0, p0, v5

    if-ne v0, v1, :cond_1c

    new-instance v0, Ljava/lang/String;

    array-length v1, p0

    sub-int/2addr v1, v6

    sget-object v3, Ljava/nio/charset/StandardCharsets;->UTF_16LE:Ljava/nio/charset/Charset;

    invoke-direct {v0, p0, v6, v1, v3}, Ljava/lang/String;-><init>([BIILjava/nio/charset/Charset;)V

    goto :goto_42

    :cond_1c
    array-length v0, p0

    if-lt v0, v6, :cond_31

    aget-byte v0, p0, v4

    if-ne v0, v1, :cond_31

    aget-byte v0, p0, v5

    if-ne v0, v3, :cond_31

    new-instance v0, Ljava/lang/String;

    array-length v1, p0

    sub-int/2addr v1, v6

    sget-object v3, Ljava/nio/charset/StandardCharsets;->UTF_16BE:Ljava/nio/charset/Charset;

    invoke-direct {v0, p0, v6, v1, v3}, Ljava/lang/String;-><init>([BIILjava/nio/charset/Charset;)V

    goto :goto_42

    :cond_31
    new-instance v0, Ljava/lang/String;

    sget-object v1, Ljava/nio/charset/StandardCharsets;->UTF_8:Ljava/nio/charset/Charset;

    invoke-direct {v0, p0, v1}, Ljava/lang/String;-><init>([BLjava/nio/charset/Charset;)V

    invoke-virtual {v0, v2}, Ljava/lang/String;->startsWith(Ljava/lang/String;)Z

    move-result p0

    if-eqz p0, :cond_42

    invoke-virtual {v0, v5}, Ljava/lang/String;->substring(I)Ljava/lang/String;

    move-result-object v0

    :cond_42
    :goto_42
    invoke-virtual {v0}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object p0

    invoke-virtual {p0}, Ljava/lang/String;->isEmpty()Z

    move-result v1

    if-nez v1, :cond_9f

    const-string v1, "<AndroidAttestation"

    invoke-virtual {p0, v1}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v3

    if-nez v3, :cond_9f

    sget-object v3, Ljava/util/Locale;->ROOT:Ljava/util/Locale;

    invoke-virtual {p0, v3}, Ljava/lang/String;->toUpperCase(Ljava/util/Locale;)Ljava/lang/String;

    move-result-object v3

    const-string v4, "<!DOCTYPE"

    invoke-virtual {v3, v4}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v3

    if-nez v3, :cond_9f

    sget-object v3, Ljava/util/Locale;->ROOT:Ljava/util/Locale;

    invoke-virtual {p0, v3}, Ljava/lang/String;->toUpperCase(Ljava/util/Locale;)Ljava/lang/String;

    move-result-object v3

    const-string v4, "<!ENTITY"

    invoke-virtual {v3, v4}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v3

    if-nez v3, :cond_9f

    :try_start_70
    invoke-static {}, Ljava/util/Base64;->getDecoder()Ljava/util/Base64$Decoder;

    move-result-object v3

    const-string v4, "\\s"

    const-string v6, ""

    invoke-virtual {p0, v4, v6}, Ljava/lang/String;->replaceAll(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object p0

    invoke-virtual {v3, p0}, Ljava/util/Base64$Decoder;->decode(Ljava/lang/String;)[B

    move-result-object p0

    array-length v3, p0

    const/high16 v4, 0x20000

    if-gt v3, v4, :cond_9d

    new-instance v3, Ljava/lang/String;

    sget-object v4, Ljava/nio/charset/StandardCharsets;->UTF_8:Ljava/nio/charset/Charset;

    invoke-direct {v3, p0, v4}, Ljava/lang/String;-><init>([BLjava/nio/charset/Charset;)V

    invoke-virtual {v3, v2}, Ljava/lang/String;->startsWith(Ljava/lang/String;)Z

    move-result p0

    if-eqz p0, :cond_96

    invoke-virtual {v3, v5}, Ljava/lang/String;->substring(I)Ljava/lang/String;

    move-result-object v3

    :cond_96
    invoke-virtual {v3, v1}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result p0
    :try_end_9a
    .catch Ljava/lang/IllegalArgumentException; {:try_start_70 .. :try_end_9a} :catch_9e

    if-eqz p0, :cond_9d

    return-object v3

    :cond_9d
    goto :goto_9f

    :catch_9e
    move-exception p0

    :cond_9f
    :goto_9f
    return-object v0
.end method

.method private static der(Ljava/lang/String;Ljava/lang/String;)[B
    .locals 6
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;
        }
    .end annotation

    invoke-virtual {p0}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object p0

    const-string v0, "EC PRIVATE KEY"

    invoke-virtual {v0, p1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v0

    const-string v1, ""

    if-eqz v0, :cond_24

    const-string v0, "BEGIN EC PARAMETERS"

    invoke-virtual {p0, v0}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v0

    if-eqz v0, :cond_24

    sget-object v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport;->EC_PARAMS_PEM:Ljava/util/regex/Pattern;

    invoke-virtual {v0, p0}, Ljava/util/regex/Pattern;->matcher(Ljava/lang/CharSequence;)Ljava/util/regex/Matcher;

    move-result-object p0

    invoke-virtual {p0, v1}, Ljava/util/regex/Matcher;->replaceAll(Ljava/lang/String;)Ljava/lang/String;

    move-result-object p0

    invoke-virtual {p0}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object p0

    :cond_24
    const-string v0, "-----"

    invoke-virtual {p0, v0}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v2

    const-string v3, "K15"

    if-eqz v2, :cond_8c

    new-instance v2, Ljava/lang/StringBuilder;

    invoke-direct {v2}, Ljava/lang/StringBuilder;-><init>()V

    const-string v4, "-----BEGIN "

    invoke-virtual {v2, v4}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v2

    invoke-virtual {v2, p1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v2

    invoke-virtual {v2, v0}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v2

    invoke-virtual {v2}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v2

    new-instance v4, Ljava/lang/StringBuilder;

    invoke-direct {v4}, Ljava/lang/StringBuilder;-><init>()V

    const-string v5, "-----END "

    invoke-virtual {v4, v5}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v4

    invoke-virtual {v4, p1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object p1

    invoke-virtual {p1, v0}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object p1

    invoke-virtual {p1}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object p1

    invoke-virtual {p0, v2}, Ljava/lang/String;->startsWith(Ljava/lang/String;)Z

    move-result v0

    if-eqz v0, :cond_84

    invoke-virtual {p0, p1}, Ljava/lang/String;->endsWith(Ljava/lang/String;)Z

    move-result v0

    if-eqz v0, :cond_84

    invoke-virtual {v2}, Ljava/lang/String;->length()I

    move-result v0

    invoke-virtual {p0, v2, v0}, Ljava/lang/String;->indexOf(Ljava/lang/String;I)I

    move-result v0

    if-gez v0, :cond_84

    invoke-virtual {v2}, Ljava/lang/String;->length()I

    move-result v0

    invoke-virtual {p0}, Ljava/lang/String;->length()I

    move-result v2

    invoke-virtual {p1}, Ljava/lang/String;->length()I

    move-result p1

    sub-int/2addr v2, p1

    invoke-virtual {p0, v0, v2}, Ljava/lang/String;->substring(II)Ljava/lang/String;

    move-result-object p0

    goto :goto_8c

    :cond_84
    new-instance p0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string p1, "Mismatched PEM headers"

    invoke-direct {p0, v3, p1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw p0

    :cond_8c
    :goto_8c
    const-string p1, "\\s"

    invoke-virtual {p0, p1, v1}, Ljava/lang/String;->replaceAll(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object p0

    :try_start_92
    invoke-static {}, Ljava/util/Base64;->getDecoder()Ljava/util/Base64$Decoder;

    move-result-object p1

    invoke-virtual {p1, p0}, Ljava/util/Base64$Decoder;->decode(Ljava/lang/String;)[B

    move-result-object p0

    array-length p1, p0

    const/16 v0, 0x10

    if-lt p1, v0, :cond_a7

    const/4 p1, 0x0

    aget-byte p1, p0, p1

    const/16 v0, 0x30

    if-ne p1, v0, :cond_a7

    return-object p0

    :cond_a7
    new-instance p0, Ljava/lang/IllegalArgumentException;

    invoke-direct {p0}, Ljava/lang/IllegalArgumentException;-><init>()V

    throw p0
    :try_end_ad
    .catch Ljava/lang/Exception; {:try_start_92 .. :try_end_ad} :catch_ad

    :catch_ad
    move-exception p0

    new-instance p0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string p1, "Invalid PEM or Base64 DER encoding"

    invoke-direct {p0, v3, p1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw p0
.end method

.method private static findRootStart(Ljava/lang/String;I)I
    .locals 3

    nop

    const-string v0, "<AndroidAttestation"

    :goto_3
    invoke-virtual {p0, v0, p1}, Ljava/lang/String;->indexOf(Ljava/lang/String;I)I

    move-result p1

    if-ltz p1, :cond_2a

    invoke-virtual {v0}, Ljava/lang/String;->length()I

    move-result v1

    add-int/2addr v1, p1

    invoke-virtual {p0}, Ljava/lang/String;->length()I

    move-result v2

    if-ge v1, v2, :cond_27

    invoke-virtual {p0, v1}, Ljava/lang/String;->charAt(I)C

    move-result v1

    const/16 v2, 0x3e

    if-eq v1, v2, :cond_26

    const/16 v2, 0x2f

    if-eq v1, v2, :cond_26

    invoke-static {v1}, Ljava/lang/Character;->isWhitespace(C)Z

    move-result v1

    if-eqz v1, :cond_27

    :cond_26
    return p1

    :cond_27
    add-int/lit8 p1, p1, 0x1

    goto :goto_3

    :cond_2a
    const/4 p0, -0x1

    return p0
.end method

.method public static normalize(Ljava/lang/String;Z)Ljava/lang/String;
    .locals 30
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Ljava/lang/Exception;
        }
    .end annotation

    move-object/from16 v0, p0

    const-string v1, "K01"

    if-eqz v0, :cond_482

    sget-object v2, Ljava/nio/charset/StandardCharsets;->UTF_8:Ljava/nio/charset/Charset;

    invoke-virtual {v0, v2}, Ljava/lang/String;->getBytes(Ljava/nio/charset/Charset;)[B

    move-result-object v2

    array-length v2, v2

    const/high16 v3, 0x20000

    if-gt v2, v3, :cond_482

    sget-object v2, Ljava/util/Locale;->ROOT:Ljava/util/Locale;

    invoke-virtual {v0, v2}, Ljava/lang/String;->toUpperCase(Ljava/util/Locale;)Ljava/lang/String;

    move-result-object v2

    const-string v4, "<!DOCTYPE"

    invoke-virtual {v2, v4}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v4

    if-nez v4, :cond_478

    const-string v4, "<!ENTITY"

    invoke-virtual {v2, v4}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v2

    if-nez v2, :cond_478

    sget-object v2, Lio/mesalabs/unica/settings/keybox/KeyboxImport;->XML_COMMENT:Ljava/util/regex/Pattern;

    invoke-virtual {v2, v0}, Ljava/util/regex/Pattern;->matcher(Ljava/lang/CharSequence;)Ljava/util/regex/Matcher;

    move-result-object v0

    const-string v2, ""

    invoke-virtual {v0, v2}, Ljava/util/regex/Matcher;->replaceAll(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    const/4 v4, 0x0

    invoke-static {v0, v4}, Lio/mesalabs/unica/settings/keybox/KeyboxImport;->findRootStart(Ljava/lang/String;I)I

    move-result v5

    const-string v6, "</AndroidAttestation>"

    invoke-virtual {v0, v6}, Ljava/lang/String;->lastIndexOf(Ljava/lang/String;)I

    move-result v7

    const-string v8, "Not an AndroidAttestation XML"

    const-string v9, "K04"

    if-ltz v5, :cond_472

    if-lt v7, v5, :cond_472

    add-int/lit8 v10, v5, 0x1

    invoke-static {v0, v10}, Lio/mesalabs/unica/settings/keybox/KeyboxImport;->findRootStart(Ljava/lang/String;I)I

    move-result v10

    if-gez v10, :cond_46a

    invoke-virtual {v6}, Ljava/lang/String;->length()I

    move-result v6

    add-int/2addr v7, v6

    invoke-virtual {v0, v5, v7}, Ljava/lang/String;->substring(II)Ljava/lang/String;

    move-result-object v0

    :try_start_57
    invoke-static {}, Lorg/xmlpull/v1/XmlPullParserFactory;->newInstance()Lorg/xmlpull/v1/XmlPullParserFactory;

    move-result-object v5

    const/4 v6, 0x1

    invoke-virtual {v5, v6}, Lorg/xmlpull/v1/XmlPullParserFactory;->setNamespaceAware(Z)V

    invoke-virtual {v5}, Lorg/xmlpull/v1/XmlPullParserFactory;->newPullParser()Lorg/xmlpull/v1/XmlPullParser;

    move-result-object v5

    new-instance v7, Ljava/io/StringReader;

    invoke-direct {v7, v0}, Ljava/io/StringReader;-><init>(Ljava/lang/String;)V

    invoke-interface {v5, v7}, Lorg/xmlpull/v1/XmlPullParser;->setInput(Ljava/io/Reader;)V

    nop

    nop

    nop

    nop

    nop

    new-instance v0, Ljava/util/ArrayList;

    invoke-direct {v0}, Ljava/util/ArrayList;-><init>()V

    new-instance v7, Ljava/util/HashSet;

    invoke-direct {v7}, Ljava/util/HashSet;-><init>()V

    new-instance v10, Ljava/util/ArrayDeque;

    invoke-direct {v10}, Ljava/util/ArrayDeque;-><init>()V

    nop

    nop

    nop

    new-instance v11, Ljava/lang/StringBuilder;

    const-string v12, "<AndroidAttestation><NumberOfKeyboxes>1</NumberOfKeyboxes><Keybox DeviceID=\"local\">"

    invoke-direct {v11, v12}, Ljava/lang/StringBuilder;-><init>(Ljava/lang/String;)V

    invoke-interface {v5}, Lorg/xmlpull/v1/XmlPullParser;->getEventType()I

    move-result v12
    :try_end_8d
    .catch Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid; {:try_start_57 .. :try_end_8d} :catch_468
    .catch Ljava/lang/Exception; {:try_start_57 .. :try_end_8d} :catch_45d

    move v15, v4

    move/from16 v17, v15

    move/from16 v18, v17

    move/from16 v19, v18

    const/4 v4, -0x1

    const/16 v16, 0x0

    const/16 v20, -0x1

    const/16 v21, 0x0

    :goto_9b
    const-string v13, "K13"

    if-eq v12, v6, :cond_41c

    :try_start_9f
    invoke-interface {v5}, Lorg/xmlpull/v1/XmlPullParser;->getDepth()I

    move-result v6
    :try_end_a3
    .catch Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid; {:try_start_9f .. :try_end_a3} :catch_468
    .catch Ljava/lang/Exception; {:try_start_9f .. :try_end_a3} :catch_45d

    const/16 v14, 0xc

    if-gt v6, v14, :cond_412

    const/4 v6, 0x4

    if-ne v12, v6, :cond_b3

    move-object/from16 v25, v1

    move-object/from16 v23, v2

    move-object/from16 v28, v10

    move-object v6, v11

    goto/16 :goto_402

    :cond_b3
    const-string v6, "X.509"

    const-string v14, "Key"

    const-string v3, "PRIVATE KEY"

    move-object/from16 v23, v2

    const-string v2, "CERTIFICATE"

    move-object/from16 v24, v6

    const-string v6, "K12"

    move-object/from16 v25, v1

    const/4 v1, 0x2

    if-ne v12, v1, :cond_30c

    :try_start_c6
    invoke-interface {v5}, Lorg/xmlpull/v1/XmlPullParser;->getName()Ljava/lang/String;

    move-result-object v1

    invoke-interface {v10}, Ljava/util/Deque;->peek()Ljava/lang/Object;

    move-result-object v22

    move/from16 v26, v15

    move-object/from16 v15, v22

    check-cast v15, Ljava/lang/String;

    invoke-interface {v5}, Lorg/xmlpull/v1/XmlPullParser;->getNamespace()Ljava/lang/String;

    move-result-object v22
    :try_end_d8
    .catch Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid; {:try_start_c6 .. :try_end_d8} :catch_468
    .catch Ljava/lang/Exception; {:try_start_c6 .. :try_end_d8} :catch_45d

    move-object/from16 v27, v11

    const-string v11, "K17"

    if-eqz v22, :cond_f1

    :try_start_de
    invoke-interface {v5}, Lorg/xmlpull/v1/XmlPullParser;->getNamespace()Ljava/lang/String;

    move-result-object v22

    invoke-virtual/range {v22 .. v22}, Ljava/lang/String;->isEmpty()Z

    move-result v22

    if-eqz v22, :cond_e9

    goto :goto_f1

    :cond_e9
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "XML namespaces are unsupported"

    invoke-direct {v0, v11, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0
    :try_end_f1
    .catch Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid; {:try_start_de .. :try_end_f1} :catch_468
    .catch Ljava/lang/Exception; {:try_start_de .. :try_end_f1} :catch_45d

    :cond_f1
    :goto_f1
    move-object/from16 v22, v3

    const-string v3, "AndroidAttestation"

    if-nez v15, :cond_108

    if-nez v17, :cond_102

    :try_start_f9
    invoke-virtual {v3, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v17

    if-eqz v17, :cond_102

    const/16 v17, 0x1

    goto :goto_10e

    :cond_102
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    invoke-direct {v0, v9, v8}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_108
    invoke-static {v1, v15}, Lio/mesalabs/unica/settings/keybox/KeyboxImport;->validParent(Ljava/lang/String;Ljava/lang/String;)Z

    move-result v28

    if-eqz v28, :cond_304

    :goto_10e
    invoke-interface {v10, v1}, Ljava/util/Deque;->push(Ljava/lang/Object;)V

    move-object/from16 v28, v10

    const-string v10, "NumberOfKeyboxes"

    invoke-virtual {v10, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v10

    if-eqz v10, :cond_143

    const/4 v10, -0x1

    if-ne v4, v10, :cond_13b

    if-nez v26, :cond_13b

    invoke-interface {v5}, Lorg/xmlpull/v1/XmlPullParser;->nextText()Ljava/lang/String;

    move-result-object v4

    invoke-virtual {v4}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object v4

    invoke-static {v4}, Ljava/lang/Integer;->parseInt(Ljava/lang/String;)I

    move-result v4

    const/4 v10, 0x1

    if-lt v4, v10, :cond_133

    invoke-interface/range {v28 .. v28}, Ljava/util/Deque;->pop()Ljava/lang/Object;

    goto :goto_143

    :cond_133
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "Single keybox required"

    invoke-direct {v0, v13, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_13b
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "Duplicate or misplaced NumberOfKeyboxes"

    invoke-direct {v0, v11, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_143
    :goto_143
    const-string v10, "Keybox"

    invoke-virtual {v10, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v10
    :try_end_149
    .catch Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid; {:try_start_f9 .. :try_end_149} :catch_468
    .catch Ljava/lang/Exception; {:try_start_f9 .. :try_end_149} :catch_45d

    const-string v13, "K06"

    if-eqz v10, :cond_171

    if-nez v18, :cond_15a

    if-gtz v26, :cond_152

    goto :goto_15a

    :cond_152
    :try_start_152
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "Mixed implicit and explicit Keybox"

    invoke-direct {v0, v13, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_15a
    :goto_15a
    nop

    add-int/lit8 v10, v26, 0x1

    move/from16 v29, v4

    const/4 v4, 0x1

    if-gt v10, v4, :cond_167

    move/from16 v26, v10

    const/16 v18, 0x1

    goto :goto_173

    :cond_167
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "K05"

    const-string v2, "Multiple keyboxes are unsupported"

    invoke-direct {v0, v1, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_171
    move/from16 v29, v4

    :goto_173
    invoke-virtual {v14, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v4

    if-eqz v4, :cond_1f6

    invoke-virtual {v3, v15}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v3

    if-eqz v3, :cond_18d

    if-nez v18, :cond_185

    if-nez v26, :cond_18d

    const/4 v3, 0x1

    goto :goto_18f

    :cond_185
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "Invalid Key position"

    invoke-direct {v0, v13, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_18d
    move/from16 v3, v26

    :goto_18f
    const/4 v4, 0x1

    if-ne v3, v4, :cond_1ee

    if-nez v16, :cond_1ee

    const-string v4, "algorithm"

    const/4 v10, 0x0

    invoke-interface {v5, v10, v4}, Lorg/xmlpull/v1/XmlPullParser;->getAttributeValue(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v4

    if-nez v4, :cond_1a0

    move-object/from16 v4, v23

    goto :goto_1aa

    :cond_1a0
    invoke-virtual {v4}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object v4

    sget-object v13, Ljava/util/Locale;->ROOT:Ljava/util/Locale;

    invoke-virtual {v4, v13}, Ljava/lang/String;->toLowerCase(Ljava/util/Locale;)Ljava/lang/String;

    move-result-object v4

    :goto_1aa
    const-string v13, "ec"

    invoke-virtual {v13, v4}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v13

    if-eqz v13, :cond_1b4

    const-string v4, "ecdsa"

    :cond_1b4
    const-string v13, "rsa"

    invoke-virtual {v13, v4}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v13

    if-nez v13, :cond_1cf

    const-string v13, "ecdsa"

    invoke-virtual {v13, v4}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v13

    if-eqz v13, :cond_1c5

    goto :goto_1cf

    :cond_1c5
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "K07"

    const-string v2, "Only RSA and ECDSA are supported"

    invoke-direct {v0, v1, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_1cf
    :goto_1cf
    invoke-interface {v7, v4}, Ljava/util/Set;->add(Ljava/lang/Object;)Z

    move-result v13

    if-eqz v13, :cond_1e4

    nop

    invoke-interface {v0}, Ljava/util/List;->clear()V

    nop

    move/from16 v26, v3

    move-object/from16 v16, v4

    move-object/from16 v21, v10

    const/4 v3, -0x1

    const/16 v19, 0x0

    goto :goto_1f9

    :cond_1e4
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "K08"

    const-string v2, "Duplicate algorithm"

    invoke-direct {v0, v1, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_1ee
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "Invalid Key position"

    invoke-direct {v0, v13, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_1f6
    const/4 v10, 0x0

    move/from16 v3, v20

    :goto_1f9
    const-string v4, "PrivateKey"

    invoke-virtual {v4, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v4

    if-eqz v4, :cond_251

    if-eqz v16, :cond_247

    if-nez v21, :cond_247

    if-nez v19, :cond_247

    invoke-interface {v5}, Lorg/xmlpull/v1/XmlPullParser;->nextText()Ljava/lang/String;

    move-result-object v4

    invoke-virtual {v4}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object v4

    const-string v13, "ENCRYPTED"

    invoke-virtual {v4, v13}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v13

    if-nez v13, :cond_23d

    const-string v13, "BEGIN RSA PRIVATE KEY"

    invoke-virtual {v4, v13}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v13

    if-eqz v13, :cond_222

    const-string v13, "RSA PRIVATE KEY"

    goto :goto_22f

    :cond_222
    const-string v13, "BEGIN EC PRIVATE KEY"

    invoke-virtual {v4, v13}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v13

    if-eqz v13, :cond_22d

    const-string v13, "EC PRIVATE KEY"

    goto :goto_22f

    :cond_22d
    move-object/from16 v13, v22

    :goto_22f
    invoke-static {v4, v13}, Lio/mesalabs/unica/settings/keybox/KeyboxImport;->der(Ljava/lang/String;Ljava/lang/String;)[B

    move-result-object v4

    invoke-static {v13, v4}, Lio/mesalabs/unica/settings/keybox/KeyboxImport;->pem(Ljava/lang/String;[B)Ljava/lang/String;

    move-result-object v4

    invoke-interface/range {v28 .. v28}, Ljava/util/Deque;->pop()Ljava/lang/Object;

    move-object/from16 v21, v4

    goto :goto_251

    :cond_23d
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "K10"

    const-string v2, "Encrypted private keys are unsupported"

    invoke-direct {v0, v1, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_247
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "K09"

    const-string v2, "Invalid PrivateKey position or count"

    invoke-direct {v0, v1, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_251
    :goto_251
    const-string v4, "CertificateChain"

    invoke-virtual {v4, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v4

    if-eqz v4, :cond_268

    if-nez v19, :cond_260

    if-eqz v21, :cond_260

    const/16 v19, 0x1

    goto :goto_268

    :cond_260
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "Invalid CertificateChain position"

    invoke-direct {v0, v11, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_268
    :goto_268
    const-string v4, "NumberOfCertificates"

    invoke-virtual {v4, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v4

    if-eqz v4, :cond_2a0

    const/4 v13, -0x1

    if-ne v3, v13, :cond_298

    invoke-interface {v0}, Ljava/util/List;->isEmpty()Z

    move-result v3

    if-eqz v3, :cond_298

    invoke-interface {v5}, Lorg/xmlpull/v1/XmlPullParser;->nextText()Ljava/lang/String;

    move-result-object v3

    invoke-virtual {v3}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object v3

    invoke-static {v3}, Ljava/lang/Integer;->parseInt(Ljava/lang/String;)I

    move-result v3

    invoke-interface/range {v28 .. v28}, Ljava/util/Deque;->pop()Ljava/lang/Object;

    const/4 v4, 0x1

    if-lt v3, v4, :cond_290

    const/16 v4, 0x9

    if-gt v3, v4, :cond_290

    goto :goto_2a1

    :cond_290
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "1 to 9 certificates required"

    invoke-direct {v0, v6, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_298
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "Duplicate or misplaced NumberOfCertificates"

    invoke-direct {v0, v11, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_2a0
    const/4 v13, -0x1

    :goto_2a1
    const-string v4, "Certificate"

    invoke-virtual {v4, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v1

    if-eqz v1, :cond_2f9

    if-eqz v16, :cond_2ef

    invoke-interface {v5}, Lorg/xmlpull/v1/XmlPullParser;->nextText()Ljava/lang/String;

    move-result-object v1

    invoke-static {v1, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport;->der(Ljava/lang/String;Ljava/lang/String;)[B

    move-result-object v1

    invoke-interface/range {v28 .. v28}, Ljava/util/Deque;->pop()Ljava/lang/Object;

    new-instance v4, Ljava/io/ByteArrayInputStream;

    invoke-direct {v4, v1}, Ljava/io/ByteArrayInputStream;-><init>([B)V

    invoke-static/range {v24 .. v24}, Ljava/security/cert/CertificateFactory;->getInstance(Ljava/lang/String;)Ljava/security/cert/CertificateFactory;

    move-result-object v1

    invoke-virtual {v1, v4}, Ljava/security/cert/CertificateFactory;->generateCertificate(Ljava/io/InputStream;)Ljava/security/cert/Certificate;

    move-result-object v1

    invoke-virtual {v4}, Ljava/io/ByteArrayInputStream;->available()I

    move-result v4

    if-nez v4, :cond_2e5

    invoke-virtual {v1}, Ljava/security/cert/Certificate;->getEncoded()[B

    move-result-object v1

    invoke-static {v2, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport;->pem(Ljava/lang/String;[B)Ljava/lang/String;

    move-result-object v1

    invoke-interface {v0, v1}, Ljava/util/List;->add(Ljava/lang/Object;)Z

    invoke-interface {v0}, Ljava/util/List;->size()I

    move-result v1

    const/16 v4, 0x9

    if-gt v1, v4, :cond_2dd

    goto :goto_2f9

    :cond_2dd
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "1 to 9 certificates required"

    invoke-direct {v0, v6, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_2e5
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "K15"

    const-string v2, "Trailing bytes after certificate"

    invoke-direct {v0, v1, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_2ef
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "K11"

    const-string v2, "Certificate outside Key"

    invoke-direct {v0, v1, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_2f9
    :goto_2f9
    move/from16 v20, v3

    move/from16 v4, v29

    move-object/from16 v1, v16

    move-object/from16 v3, v21

    move/from16 v15, v26

    goto :goto_31a

    :cond_304
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "Invalid XML element nesting"

    invoke-direct {v0, v11, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_30c
    move-object/from16 v22, v3

    move-object/from16 v28, v10

    move-object/from16 v27, v11

    move/from16 v26, v15

    const/4 v10, 0x0

    const/4 v13, -0x1

    move-object/from16 v1, v16

    move-object/from16 v3, v21

    :goto_31a
    const/4 v11, 0x3

    if-ne v12, v11, :cond_3f6

    invoke-interface {v5}, Lorg/xmlpull/v1/XmlPullParser;->getName()Ljava/lang/String;

    move-result-object v10

    invoke-virtual {v14, v10}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v10

    if-eqz v10, :cond_3f6

    if-eqz v3, :cond_3ee

    invoke-interface {v0}, Ljava/util/List;->isEmpty()Z

    move-result v10

    if-nez v10, :cond_3ee

    invoke-interface {v0}, Ljava/util/List;->size()I

    move-result v10
    :try_end_333
    .catch Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid; {:try_start_152 .. :try_end_333} :catch_468
    .catch Ljava/lang/Exception; {:try_start_152 .. :try_end_333} :catch_45d

    const/16 v14, 0x9

    if-gt v10, v14, :cond_3ee

    :try_start_337
    new-instance v6, Ljava/util/ArrayList;

    invoke-direct {v6}, Ljava/util/ArrayList;-><init>()V

    invoke-static/range {v24 .. v24}, Ljava/security/cert/CertificateFactory;->getInstance(Ljava/lang/String;)Ljava/security/cert/CertificateFactory;

    move-result-object v10

    invoke-interface {v0}, Ljava/util/List;->iterator()Ljava/util/Iterator;

    move-result-object v14

    :goto_344
    invoke-interface {v14}, Ljava/util/Iterator;->hasNext()Z

    move-result v16

    if-eqz v16, :cond_367

    invoke-interface {v14}, Ljava/util/Iterator;->next()Ljava/lang/Object;

    move-result-object v16

    move-object/from16 v13, v16

    check-cast v13, Ljava/lang/String;

    new-instance v11, Ljava/io/ByteArrayInputStream;

    invoke-static {v13, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport;->der(Ljava/lang/String;Ljava/lang/String;)[B

    move-result-object v13

    invoke-direct {v11, v13}, Ljava/io/ByteArrayInputStream;-><init>([B)V

    invoke-virtual {v10, v11}, Ljava/security/cert/CertificateFactory;->generateCertificate(Ljava/io/InputStream;)Ljava/security/cert/Certificate;

    move-result-object v11

    check-cast v11, Ljava/security/cert/X509Certificate;

    invoke-interface {v6, v11}, Ljava/util/List;->add(Ljava/lang/Object;)Z

    const/4 v11, 0x3

    const/4 v13, -0x1

    goto :goto_344

    :cond_367
    const-string v2, "BEGIN RSA PRIVATE KEY"

    invoke-virtual {v3, v2}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v2

    if-eqz v2, :cond_372

    const-string v2, "RSA PRIVATE KEY"

    goto :goto_37f

    :cond_372
    const-string v2, "BEGIN EC PRIVATE KEY"

    invoke-virtual {v3, v2}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v2

    if-eqz v2, :cond_37d

    const-string v2, "EC PRIVATE KEY"

    goto :goto_37f

    :cond_37d
    move-object/from16 v2, v22

    :goto_37f
    invoke-static {v3, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport;->der(Ljava/lang/String;Ljava/lang/String;)[B

    move-result-object v2

    invoke-static {v1, v2, v6}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation;->validate(Ljava/lang/String;[BLjava/util/List;)[B

    move-result-object v2

    move-object/from16 v3, v22

    invoke-static {v3, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport;->pem(Ljava/lang/String;[B)Ljava/lang/String;

    move-result-object v2
    :try_end_38d
    .catch Ljava/lang/Exception; {:try_start_337 .. :try_end_38d} :catch_3e0
    .catch Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid; {:try_start_337 .. :try_end_38d} :catch_468

    nop

    :try_start_38e
    const-string v3, "<Key algorithm=\""

    move-object/from16 v6, v27

    invoke-virtual {v6, v3}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v3

    invoke-virtual {v3, v1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    const-string v3, "\"><PrivateKey format=\"pem\">"

    invoke-virtual {v1, v3}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    invoke-virtual {v1, v2}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    const-string v3, "</PrivateKey><CertificateChain><NumberOfCertificates>"

    invoke-virtual {v1, v3}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    invoke-interface {v0}, Ljava/util/List;->size()I

    move-result v3

    invoke-virtual {v1, v3}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;

    move-result-object v1

    const-string v3, "</NumberOfCertificates>"

    invoke-virtual {v1, v3}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    invoke-interface {v0}, Ljava/util/List;->iterator()Ljava/util/Iterator;

    move-result-object v1

    :goto_3bb
    invoke-interface {v1}, Ljava/util/Iterator;->hasNext()Z

    move-result v3

    if-eqz v3, :cond_3d7

    invoke-interface {v1}, Ljava/util/Iterator;->next()Ljava/lang/Object;

    move-result-object v3

    check-cast v3, Ljava/lang/String;

    const-string v10, "<Certificate format=\"pem\">"

    invoke-virtual {v6, v10}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v10

    invoke-virtual {v10, v3}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v3

    const-string v10, "</Certificate>"

    invoke-virtual {v3, v10}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    goto :goto_3bb

    :cond_3d7
    const-string v1, "</CertificateChain></Key>"

    invoke-virtual {v6, v1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-object/from16 v21, v2

    const/4 v1, 0x0

    goto :goto_3fa

    :catch_3e0
    move-exception v0

    new-instance v1, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v2, "K16"

    const-string v3, "Key/certificate cryptographic validation failed"

    invoke-direct {v1, v2, v3}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    invoke-virtual {v1, v0}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;->initCause(Ljava/lang/Throwable;)Ljava/lang/Throwable;

    throw v1

    :cond_3ee
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "Each key needs a private key and 1-9 certificates"

    invoke-direct {v0, v6, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_3f6
    move-object/from16 v6, v27

    move-object/from16 v21, v3

    :goto_3fa
    const/4 v2, 0x3

    if-ne v12, v2, :cond_400

    invoke-interface/range {v28 .. v28}, Ljava/util/Deque;->pop()Ljava/lang/Object;

    :cond_400
    move-object/from16 v16, v1

    :goto_402
    invoke-interface {v5}, Lorg/xmlpull/v1/XmlPullParser;->next()I

    move-result v12

    move-object v11, v6

    move-object/from16 v2, v23

    move-object/from16 v1, v25

    move-object/from16 v10, v28

    const/high16 v3, 0x20000

    const/4 v6, 0x1

    goto/16 :goto_9b

    :cond_412
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "K03"

    const-string v2, "XML nesting too deep"

    invoke-direct {v0, v1, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_41c
    move-object/from16 v25, v1

    move-object v6, v11

    move/from16 v26, v15

    const/4 v4, 0x1

    if-ne v15, v4, :cond_455

    if-eqz p1, :cond_42d

    invoke-interface {v7}, Ljava/util/Set;->isEmpty()Z

    move-result v0

    if-nez v0, :cond_455

    goto :goto_434

    :cond_42d
    invoke-interface {v7}, Ljava/util/Set;->size()I

    move-result v0

    const/4 v1, 0x2

    if-ne v0, v1, :cond_455

    :goto_434
    if-nez v16, :cond_455

    const-string v0, "</Keybox></AndroidAttestation>"

    invoke-virtual {v6, v0}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    invoke-virtual {v6}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v0

    sget-object v1, Ljava/nio/charset/StandardCharsets;->UTF_8:Ljava/nio/charset/Charset;

    invoke-virtual {v0, v1}, Ljava/lang/String;->getBytes(Ljava/nio/charset/Charset;)[B

    move-result-object v1

    array-length v1, v1

    const/high16 v2, 0x20000

    if-gt v1, v2, :cond_44b

    return-object v0

    :cond_44b
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "Normalized keybox exceeds 128 KiB limit"

    move-object/from16 v2, v25

    invoke-direct {v0, v2, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_455
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "Valid single keybox required"

    invoke-direct {v0, v13, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0
    :try_end_45d
    .catch Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid; {:try_start_38e .. :try_end_45d} :catch_468
    .catch Ljava/lang/Exception; {:try_start_38e .. :try_end_45d} :catch_45d

    :catch_45d
    move-exception v0

    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "K14"

    const-string v2, "Malformed keybox XML or PEM encoding"

    invoke-direct {v0, v1, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :catch_468
    move-exception v0

    throw v0

    :cond_46a
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "Duplicate AndroidAttestation root"

    invoke-direct {v0, v9, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_472
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    invoke-direct {v0, v9, v8}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_478
    new-instance v0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v1, "K02"

    const-string v2, "External XML declarations are disallowed"

    invoke-direct {v0, v1, v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw v0

    :cond_482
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
    .locals 5

    const-string v0, "AndroidAttestation"

    invoke-virtual {v0, p1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v0

    const-string v1, "Keybox"

    const/4 v2, 0x1

    const-string v3, "Key"

    const/4 v4, 0x0

    if-eqz v0, :cond_25

    const-string p1, "NumberOfKeyboxes"

    invoke-virtual {p1, p0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p1

    if-nez p1, :cond_24

    invoke-virtual {v1, p0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p1

    if-nez p1, :cond_24

    invoke-virtual {v3, p0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_23

    goto :goto_24

    :cond_23
    move v2, v4

    :cond_24
    :goto_24
    return v2

    :cond_25
    invoke-virtual {v1, p1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v0

    if-eqz v0, :cond_30

    invoke-virtual {v3, p0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    return p0

    :cond_30
    invoke-virtual {v3, p1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v0

    const-string v1, "CertificateChain"

    if-eqz v0, :cond_49

    const-string p1, "PrivateKey"

    invoke-virtual {p1, p0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p1

    if-nez p1, :cond_48

    invoke-virtual {v1, p0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_47

    goto :goto_48

    :cond_47
    move v2, v4

    :cond_48
    :goto_48
    return v2

    :cond_49
    invoke-virtual {v1, p1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p1

    if-eqz p1, :cond_62

    const-string p1, "NumberOfCertificates"

    invoke-virtual {p1, p0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p1

    if-nez p1, :cond_61

    const-string p1, "Certificate"

    invoke-virtual {p1, p0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_60

    goto :goto_61

    :cond_60
    move v2, v4

    :cond_61
    :goto_61
    return v2

    :cond_62
    return v4
.end method
