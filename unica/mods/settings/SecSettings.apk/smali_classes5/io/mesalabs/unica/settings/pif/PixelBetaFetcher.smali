.class public final Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;
.super Ljava/lang/Object;
.source "PixelBetaFetcher.java"


# annotations
.annotation system Ldalvik/annotation/MemberClasses;
    value = {
        Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;,
        Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;,
        Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Source;
    }
.end annotation


# static fields
.field static final ALLOWED_HOST:Ljava/lang/String; = "raw.githubusercontent.com"

.field private static final CATALOG_MAX_BYTES:I = 0x100000

.field private static final CATALOG_MAX_NAMES:I = 0x40

.field private static final CATALOG_MAX_PROFILES:I = 0x100

.field static final CATALOG_URL:Ljava/lang/String; = "https://raw.githubusercontent.com/PixelOS-External/pixel_catalog/main/catalog.json"

.field private static final FINGERPRINT_PATTERN:Ljava/util/regex/Pattern;

.field public static final RECOMMENDED_CODENAME:Ljava/lang/String; = "bluejay"

.field private static final RECOMMENDED_PROFILE:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;


# instance fields
.field private final source:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Source;


# direct methods
.method public static synthetic $r8$lambda$SsqB-M2bFJ_aRDl7Ja1Do2OwFs4(Ljava/lang/String;)Ljava/lang/String;
    .locals 0

    invoke-static {p0}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->request(Ljava/lang/String;)Ljava/lang/String;

    move-result-object p0

    return-object p0
.end method

.method static bridge synthetic -$$Nest$sfgetRECOMMENDED_PROFILE()Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;
    .locals 1

    sget-object v0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->RECOMMENDED_PROFILE:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;

    return-object v0
.end method

.method static constructor <clinit>()V
    .locals 12

    new-instance v0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;

    const/4 v10, 0x0

    const-string v11, "32"

    const-string v1, "bluejay"

    const-string v2, "Pixel 6a"

    const-string v3, "google"

    const-string v4, "bluejay"

    const-string v5, "bluejay"

    const-string v6, "google/bluejay/bluejay:17/CP4A.261205.008.B2/16937301:user/release-keys"

    const-string v7, "CP4A.261205.008.B2"

    const-string v8, "2026-12-05"

    const-string v9, "2026-11-21"

    invoke-direct/range {v0 .. v11}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;-><init>(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;ZLjava/lang/String;)V

    sput-object v0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->RECOMMENDED_PROFILE:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;

    const-string v0, "^[^/]+/[^/]+/[^:]+:[^/]+/[^/]+/[^:]+:[^/]+/[^:]+$"

    invoke-static {v0}, Ljava/util/regex/Pattern;->compile(Ljava/lang/String;)Ljava/util/regex/Pattern;

    move-result-object v0

    sput-object v0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->FINGERPRINT_PATTERN:Ljava/util/regex/Pattern;

    return-void
.end method

.method public constructor <init>()V
    .locals 1

    new-instance v0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$$ExternalSyntheticLambda0;

    invoke-direct {v0}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$$ExternalSyntheticLambda0;-><init>()V

    invoke-direct {p0, v0}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;-><init>(Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Source;)V

    return-void
.end method

.method public constructor <init>(Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Source;)V
    .locals 0

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    iput-object p1, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->source:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Source;

    return-void
.end method

.method private static addCatalogEntries(Ljava/util/List;Lorg/json/JSONArray;Ljava/util/Map;Ljava/util/Map;Ljava/lang/String;)V
    .locals 3
    .annotation system Ldalvik/annotation/Signature;
        value = {
            "(",
            "Ljava/util/List<",
            "Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;",
            ">;",
            "Lorg/json/JSONArray;",
            "Ljava/util/Map<",
            "Ljava/lang/String;",
            "Ljava/lang/String;",
            ">;",
            "Ljava/util/Map<",
            "Ljava/lang/String;",
            "Ljava/lang/String;",
            ">;",
            "Ljava/lang/String;",
            ")V"
        }
    .end annotation

    if-nez p1, :cond_3

    return-void

    :cond_3
    const/4 v0, 0x0

    :goto_4
    invoke-virtual {p1}, Lorg/json/JSONArray;->length()I

    move-result v1

    if-ge v0, v1, :cond_25

    invoke-interface {p0}, Ljava/util/List;->size()I

    move-result v1

    const/16 v2, 0x100

    if-ge v1, v2, :cond_25

    invoke-virtual {p1, v0}, Lorg/json/JSONArray;->optJSONObject(I)Lorg/json/JSONObject;

    move-result-object v1

    if-nez v1, :cond_19

    goto :goto_22

    :cond_19
    invoke-static {v1, p2, p3, p4}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->profileFromEntry(Lorg/json/JSONObject;Ljava/util/Map;Ljava/util/Map;Ljava/lang/String;)Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;

    move-result-object v1

    if-eqz v1, :cond_22

    invoke-interface {p0, v1}, Ljava/util/List;->add(Ljava/lang/Object;)Z

    :cond_22
    :goto_22
    add-int/lit8 v0, v0, 0x1

    goto :goto_4

    :cond_25
    return-void
.end method

.method public static checkUrl(Ljava/net/URL;)V
    .locals 2
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Ljava/io/IOException;
        }
    .end annotation

    if-eqz p0, :cond_3c

    const-string v0, "https"

    invoke-virtual {p0}, Ljava/net/URL;->getProtocol()Ljava/lang/String;

    move-result-object v1

    invoke-virtual {v0, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v0

    if-eqz v0, :cond_3c

    invoke-virtual {p0}, Ljava/net/URL;->getHost()Ljava/lang/String;

    move-result-object v0

    const-string v1, "raw.githubusercontent.com"

    invoke-virtual {v1, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v0

    if-eqz v0, :cond_3c

    invoke-virtual {p0}, Ljava/net/URL;->getUserInfo()Ljava/lang/String;

    move-result-object v0

    if-nez v0, :cond_3c

    invoke-virtual {p0}, Ljava/net/URL;->getPort()I

    move-result v0

    const/4 v1, -0x1

    if-eq v0, v1, :cond_2f

    invoke-virtual {p0}, Ljava/net/URL;->getPort()I

    move-result v0

    const/16 v1, 0x1bb

    if-ne v0, v1, :cond_3c

    :cond_2f
    invoke-virtual {p0}, Ljava/net/URL;->toString()Ljava/lang/String;

    move-result-object p0

    const-string v0, "https://raw.githubusercontent.com/PixelOS-External/pixel_catalog/main/catalog.json"

    invoke-virtual {v0, p0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_3c

    return-void

    :cond_3c
    new-instance p0, Ljava/io/IOException;

    const-string v0, "Disallowed catalog URL"

    invoke-direct {p0, v0}, Ljava/io/IOException;-><init>(Ljava/lang/String;)V

    throw p0
.end method

.method private static codenameOrNull(Ljava/lang/String;)Ljava/lang/String;
    .locals 5

    if-nez p0, :cond_5

    const-string p0, ""

    goto :goto_9

    :cond_5
    invoke-virtual {p0}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object p0

    :goto_9
    invoke-virtual {p0}, Ljava/lang/String;->isEmpty()Z

    move-result v0

    const/4 v1, 0x0

    if-nez v0, :cond_50

    invoke-virtual {p0}, Ljava/lang/String;->length()I

    move-result v0

    const/16 v2, 0x28

    if-le v0, v2, :cond_19

    goto :goto_50

    :cond_19
    const/4 v0, 0x0

    move v2, v0

    :goto_1b
    invoke-virtual {p0}, Ljava/lang/String;->length()I

    move-result v3

    if-ge v2, v3, :cond_4f

    invoke-virtual {p0, v2}, Ljava/lang/String;->charAt(I)C

    move-result v3

    const/16 v4, 0x41

    if-lt v3, v4, :cond_2d

    const/16 v4, 0x5a

    if-le v3, v4, :cond_48

    :cond_2d
    const/16 v4, 0x61

    if-lt v3, v4, :cond_35

    const/16 v4, 0x7a

    if-le v3, v4, :cond_48

    :cond_35
    const/16 v4, 0x30

    if-lt v3, v4, :cond_3d

    const/16 v4, 0x39

    if-le v3, v4, :cond_48

    :cond_3d
    const/16 v4, 0x5f

    if-eq v3, v4, :cond_48

    const/16 v4, 0x2d

    if-ne v3, v4, :cond_46

    goto :goto_48

    :cond_46
    move v3, v0

    goto :goto_49

    :cond_48
    :goto_48
    const/4 v3, 0x1

    :goto_49
    if-nez v3, :cond_4c

    return-object v1

    :cond_4c
    add-int/lit8 v2, v2, 0x1

    goto :goto_1b

    :cond_4f
    return-object p0

    :cond_50
    :goto_50
    return-object v1
.end method

.method private static isSafeDeviceValue(Ljava/lang/String;I)Z
    .locals 2

    const/4 v0, 0x0

    if-eqz p0, :cond_21

    invoke-virtual {p0}, Ljava/lang/String;->length()I

    move-result v1

    if-le v1, p1, :cond_a

    goto :goto_21

    :cond_a
    move p1, v0

    :goto_b
    invoke-virtual {p0}, Ljava/lang/String;->length()I

    move-result v1

    if-ge p1, v1, :cond_1f

    invoke-virtual {p0, p1}, Ljava/lang/String;->charAt(I)C

    move-result v1

    invoke-static {v1}, Ljava/lang/Character;->isISOControl(C)Z

    move-result v1

    if-eqz v1, :cond_1c

    return v0

    :cond_1c
    add-int/lit8 p1, p1, 0x1

    goto :goto_b

    :cond_1f
    const/4 p0, 0x1

    return p0

    :cond_21
    :goto_21
    return v0
.end method

.method static isValidFingerprint(Ljava/lang/String;)Z
    .locals 2

    if-eqz p0, :cond_18

    invoke-virtual {p0}, Ljava/lang/String;->length()I

    move-result v0

    const/16 v1, 0x200

    if-gt v0, v1, :cond_18

    sget-object v0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->FINGERPRINT_PATTERN:Ljava/util/regex/Pattern;

    invoke-virtual {v0, p0}, Ljava/util/regex/Pattern;->matcher(Ljava/lang/CharSequence;)Ljava/util/regex/Matcher;

    move-result-object p0

    invoke-virtual {p0}, Ljava/util/regex/Matcher;->matches()Z

    move-result p0

    if-eqz p0, :cond_18

    const/4 p0, 0x1

    goto :goto_19

    :cond_18
    const/4 p0, 0x0

    :goto_19
    return p0
.end method

.method private static isValidPatch(Ljava/lang/String;)Z
    .locals 2

    const/4 v0, 0x0

    if-eqz p0, :cond_13

    const-string v1, "\\d{4}-\\d{2}-\\d{2}"

    invoke-virtual {p0, v1}, Ljava/lang/String;->matches(Ljava/lang/String;)Z

    move-result v1

    if-nez v1, :cond_c

    goto :goto_13

    :cond_c
    :try_start_c
    invoke-static {p0}, Ljava/time/LocalDate;->parse(Ljava/lang/CharSequence;)Ljava/time/LocalDate;
    :try_end_f
    .catch Ljava/lang/RuntimeException; {:try_start_c .. :try_end_f} :catch_11

    const/4 p0, 0x1

    return p0

    :catch_11
    move-exception p0

    return v0

    :cond_13
    :goto_13
    return v0
.end method

.method static parseCatalog(Ljava/lang/String;)Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;
    .locals 14
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Ljava/lang/Exception;
        }
    .end annotation

    const-string v0, "\ufeff"

    invoke-virtual {p0, v0}, Ljava/lang/String;->startsWith(Ljava/lang/String;)Z

    move-result v0

    const/4 v1, 0x1

    if-eqz v0, :cond_d

    invoke-virtual {p0, v1}, Ljava/lang/String;->substring(I)Ljava/lang/String;

    move-result-object p0

    :cond_d
    new-instance v0, Lorg/json/JSONObject;

    invoke-virtual {p0}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object p0

    invoke-direct {v0, p0}, Lorg/json/JSONObject;-><init>(Ljava/lang/String;)V

    const-string p0, "profiles"

    invoke-virtual {v0, p0}, Lorg/json/JSONObject;->optJSONArray(Ljava/lang/String;)Lorg/json/JSONArray;

    move-result-object p0

    const-string v2, "stable"

    invoke-virtual {v0, v2}, Lorg/json/JSONObject;->optJSONArray(Ljava/lang/String;)Lorg/json/JSONArray;

    move-result-object v2

    const-string v3, "catalog has no profiles"

    if-nez p0, :cond_2f

    if-eqz v2, :cond_29

    goto :goto_2f

    :cond_29
    new-instance p0, Ljava/lang/IllegalArgumentException;

    invoke-direct {p0, v3}, Ljava/lang/IllegalArgumentException;-><init>(Ljava/lang/String;)V

    throw p0

    :cond_2f
    :goto_2f
    const-string v4, "default_initial_sdk"

    const-string v5, ""

    invoke-virtual {v0, v4, v5}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v4

    invoke-static {v4}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->validSdk(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v9

    const-string v4, "generation_order"

    invoke-static {v0, v4}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->readCodenameList(Lorg/json/JSONObject;Ljava/lang/String;)Ljava/util/List;

    move-result-object v10

    const-string v4, "picker_order"

    invoke-static {v0, v4}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->readCodenameList(Lorg/json/JSONObject;Ljava/lang/String;)Ljava/util/List;

    move-result-object v11

    const-string v4, "models"

    const/4 v6, 0x0

    invoke-static {v0, v4, v6}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->readStringMap(Lorg/json/JSONObject;Ljava/lang/String;Z)Ljava/util/Map;

    move-result-object v12

    const-string v4, "initial_sdk"

    invoke-static {v0, v4, v1}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->readStringMap(Lorg/json/JSONObject;Ljava/lang/String;Z)Ljava/util/Map;

    move-result-object v13

    const-string v1, "default_codename"

    invoke-virtual {v0, v1, v5}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    invoke-static {v0}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->codenameOrNull(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v8

    new-instance v0, Ljava/util/LinkedHashMap;

    invoke-direct {v0}, Ljava/util/LinkedHashMap;-><init>()V

    new-instance v1, Ljava/util/ArrayList;

    invoke-direct {v1}, Ljava/util/ArrayList;-><init>()V

    invoke-static {v1, p0, v12, v13, v9}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->addCatalogEntries(Ljava/util/List;Lorg/json/JSONArray;Ljava/util/Map;Ljava/util/Map;Ljava/lang/String;)V

    invoke-static {v1, v2, v12, v13, v9}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->addCatalogEntries(Ljava/util/List;Lorg/json/JSONArray;Ljava/util/Map;Ljava/util/Map;Ljava/lang/String;)V

    invoke-interface {v1}, Ljava/util/List;->iterator()Ljava/util/Iterator;

    move-result-object p0

    :goto_72
    invoke-interface {p0}, Ljava/util/Iterator;->hasNext()Z

    move-result v1

    if-eqz v1, :cond_96

    invoke-interface {p0}, Ljava/util/Iterator;->next()Ljava/lang/Object;

    move-result-object v1

    check-cast v1, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;

    iget-object v2, v1, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->codename:Ljava/lang/String;

    invoke-interface {v0, v2}, Ljava/util/Map;->get(Ljava/lang/Object;)Ljava/lang/Object;

    move-result-object v2

    check-cast v2, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;

    if-eqz v2, :cond_90

    iget-boolean v4, v1, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->isCanary:Z

    if-eqz v4, :cond_95

    iget-boolean v2, v2, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->isCanary:Z

    if-nez v2, :cond_95

    :cond_90
    iget-object v2, v1, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->codename:Ljava/lang/String;

    invoke-interface {v0, v2, v1}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    :cond_95
    goto :goto_72

    :cond_96
    new-instance v7, Ljava/util/ArrayList;

    invoke-interface {v0}, Ljava/util/Map;->values()Ljava/util/Collection;

    move-result-object p0

    invoke-direct {v7, p0}, Ljava/util/ArrayList;-><init>(Ljava/util/Collection;)V

    invoke-interface {v7}, Ljava/util/List;->isEmpty()Z

    move-result p0

    if-nez p0, :cond_ab

    new-instance v6, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;

    invoke-direct/range {v6 .. v13}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;-><init>(Ljava/util/List;Ljava/lang/String;Ljava/lang/String;Ljava/util/List;Ljava/util/List;Ljava/util/Map;Ljava/util/Map;)V

    return-object v6

    :cond_ab
    new-instance p0, Ljava/lang/IllegalArgumentException;

    invoke-direct {p0, v3}, Ljava/lang/IllegalArgumentException;-><init>(Ljava/lang/String;)V

    throw p0
.end method

.method private static profileFromEntry(Lorg/json/JSONObject;Ljava/util/Map;Ljava/util/Map;Ljava/lang/String;)Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;
    .locals 16
    .annotation system Ldalvik/annotation/Signature;
        value = {
            "(",
            "Lorg/json/JSONObject;",
            "Ljava/util/Map<",
            "Ljava/lang/String;",
            "Ljava/lang/String;",
            ">;",
            "Ljava/util/Map<",
            "Ljava/lang/String;",
            "Ljava/lang/String;",
            ">;",
            "Ljava/lang/String;",
            ")",
            "Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;"
        }
    .end annotation

    move-object/from16 v0, p0

    const-string v1, "codename"

    const-string v2, ""

    invoke-virtual {v0, v1, v2}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v1

    invoke-static {v1}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->codenameOrNull(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v4

    const-string v1, "fingerprint"

    invoke-virtual {v0, v1, v2}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v1

    invoke-virtual {v1}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object v9

    const/4 v1, 0x0

    if-eqz v4, :cond_fc

    invoke-static {v9}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->isValidFingerprint(Ljava/lang/String;)Z

    move-result v3

    if-nez v3, :cond_23

    goto/16 :goto_fc

    :cond_23
    const-string v3, "model"

    invoke-virtual {v0, v3, v2}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v3

    invoke-virtual {v3}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object v3

    invoke-virtual {v3}, Ljava/lang/String;->isEmpty()Z

    move-result v5

    if-eqz v5, :cond_3e

    move-object/from16 v3, p1

    invoke-interface {v3, v4}, Ljava/util/Map;->get(Ljava/lang/Object;)Ljava/lang/Object;

    move-result-object v3

    check-cast v3, Ljava/lang/String;

    if-nez v3, :cond_3e

    move-object v3, v4

    :cond_3e
    invoke-virtual {v3}, Ljava/lang/String;->length()I

    move-result v5

    const/4 v6, 0x0

    const/16 v7, 0x64

    if-le v5, v7, :cond_4b

    invoke-virtual {v3, v6, v7}, Ljava/lang/String;->substring(II)Ljava/lang/String;

    move-result-object v3

    :cond_4b
    move-object v5, v3

    const-string v3, "brand"

    invoke-virtual {v0, v3, v2}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v3

    invoke-virtual {v3}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object v3

    invoke-virtual {v3}, Ljava/lang/String;->isEmpty()Z

    move-result v8

    if-eqz v8, :cond_5e

    const-string v3, "google"

    :cond_5e
    const-string v8, "device"

    invoke-virtual {v0, v8, v2}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v8

    invoke-virtual {v8}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object v8

    invoke-virtual {v8}, Ljava/lang/String;->isEmpty()Z

    move-result v10

    if-eqz v10, :cond_6f

    move-object v8, v4

    :cond_6f
    const-string v10, "product"

    invoke-virtual {v0, v10, v2}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v10

    invoke-virtual {v10}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object v10

    invoke-virtual {v10}, Ljava/lang/String;->isEmpty()Z

    move-result v11

    if-eqz v11, :cond_80

    move-object v10, v8

    :cond_80
    const-string v11, "buildId"

    invoke-virtual {v0, v11, v2}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v11

    invoke-virtual {v11}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object v11

    const-string v12, "securityPatch"

    invoke-virtual {v0, v12, v2}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v12

    invoke-virtual {v12}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object v12

    invoke-static {v12}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->isValidPatch(Ljava/lang/String;)Z

    move-result v13

    if-nez v13, :cond_9e

    invoke-static {v11}, Lio/mesalabs/unica/settings/pif/PifImport;->securityPatchFromBuildId(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v12

    :cond_9e
    if-nez v12, :cond_a1

    move-object v12, v2

    :cond_a1
    const-string v13, "releaseDate"

    invoke-virtual {v0, v13, v2}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v13

    invoke-virtual {v13}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object v13

    invoke-virtual {v13}, Ljava/lang/String;->isEmpty()Z

    move-result v14

    if-eqz v14, :cond_b2

    move-object v13, v1

    :cond_b2
    const-string v14, "initialSdk"

    invoke-virtual {v0, v14, v2}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v2

    invoke-static {v2}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->validSdk(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v2

    if-nez v2, :cond_c6

    move-object/from16 v2, p2

    invoke-interface {v2, v8}, Ljava/util/Map;->get(Ljava/lang/Object;)Ljava/lang/Object;

    move-result-object v2

    check-cast v2, Ljava/lang/String;

    :cond_c6
    if-nez v2, :cond_cb

    move-object/from16 v14, p3

    goto :goto_cc

    :cond_cb
    move-object v14, v2

    :goto_cc
    const/16 v2, 0x40

    invoke-static {v3, v2}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->isSafeDeviceValue(Ljava/lang/String;I)Z

    move-result v15

    if-eqz v15, :cond_fb

    invoke-static {v8, v2}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->isSafeDeviceValue(Ljava/lang/String;I)Z

    move-result v2

    if-eqz v2, :cond_fb

    invoke-static {v10, v7}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->isSafeDeviceValue(Ljava/lang/String;I)Z

    move-result v2

    if-eqz v2, :cond_fb

    invoke-static {v11, v7}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->isSafeDeviceValue(Ljava/lang/String;I)Z

    move-result v2

    if-nez v2, :cond_e7

    goto :goto_fb

    :cond_e7
    move-object v1, v3

    new-instance v3, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;

    const-string v2, "isCanary"

    invoke-virtual {v0, v2, v6}, Lorg/json/JSONObject;->optBoolean(Ljava/lang/String;Z)Z

    move-result v0

    move-object v6, v1

    move-object v7, v8

    move-object v8, v10

    move-object v10, v11

    move-object v11, v12

    move-object v12, v13

    move v13, v0

    invoke-direct/range {v3 .. v14}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;-><init>(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;ZLjava/lang/String;)V

    return-object v3

    :cond_fb
    :goto_fb
    return-object v1

    :cond_fc
    :goto_fc
    return-object v1
.end method

.method private static readCodenameList(Lorg/json/JSONObject;Ljava/lang/String;)Ljava/util/List;
    .locals 3
    .annotation system Ldalvik/annotation/Signature;
        value = {
            "(",
            "Lorg/json/JSONObject;",
            "Ljava/lang/String;",
            ")",
            "Ljava/util/List<",
            "Ljava/lang/String;",
            ">;"
        }
    .end annotation

    invoke-virtual {p0, p1}, Lorg/json/JSONObject;->optJSONArray(Ljava/lang/String;)Lorg/json/JSONArray;

    move-result-object p0

    if-nez p0, :cond_c

    new-instance p0, Ljava/util/ArrayList;

    invoke-direct {p0}, Ljava/util/ArrayList;-><init>()V

    return-object p0

    :cond_c
    new-instance p1, Ljava/util/ArrayList;

    invoke-direct {p1}, Ljava/util/ArrayList;-><init>()V

    const/4 v0, 0x0

    :goto_12
    invoke-virtual {p0}, Lorg/json/JSONArray;->length()I

    move-result v1

    if-ge v0, v1, :cond_38

    invoke-interface {p1}, Ljava/util/List;->size()I

    move-result v1

    const/16 v2, 0x40

    if-ge v1, v2, :cond_38

    const-string v1, ""

    invoke-virtual {p0, v0, v1}, Lorg/json/JSONArray;->optString(ILjava/lang/String;)Ljava/lang/String;

    move-result-object v1

    invoke-static {v1}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->codenameOrNull(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v1

    if-eqz v1, :cond_35

    invoke-interface {p1, v1}, Ljava/util/List;->contains(Ljava/lang/Object;)Z

    move-result v2

    if-nez v2, :cond_35

    invoke-interface {p1, v1}, Ljava/util/List;->add(Ljava/lang/Object;)Z

    :cond_35
    add-int/lit8 v0, v0, 0x1

    goto :goto_12

    :cond_38
    return-object p1
.end method

.method private static readStringMap(Lorg/json/JSONObject;Ljava/lang/String;Z)Ljava/util/Map;
    .locals 5
    .annotation system Ldalvik/annotation/Signature;
        value = {
            "(",
            "Lorg/json/JSONObject;",
            "Ljava/lang/String;",
            "Z)",
            "Ljava/util/Map<",
            "Ljava/lang/String;",
            "Ljava/lang/String;",
            ">;"
        }
    .end annotation

    invoke-virtual {p0, p1}, Lorg/json/JSONObject;->optJSONObject(Ljava/lang/String;)Lorg/json/JSONObject;

    move-result-object p0

    new-instance p1, Ljava/util/HashMap;

    invoke-direct {p1}, Ljava/util/HashMap;-><init>()V

    if-nez p0, :cond_c

    return-object p1

    :cond_c
    invoke-virtual {p0}, Lorg/json/JSONObject;->names()Lorg/json/JSONArray;

    move-result-object v0

    if-nez v0, :cond_13

    return-object p1

    :cond_13
    const/4 v1, 0x0

    :goto_14
    invoke-virtual {v0}, Lorg/json/JSONArray;->length()I

    move-result v2

    if-ge v1, v2, :cond_59

    invoke-interface {p1}, Ljava/util/Map;->size()I

    move-result v2

    const/16 v3, 0x40

    if-ge v2, v3, :cond_59

    const-string v2, ""

    invoke-virtual {v0, v1, v2}, Lorg/json/JSONArray;->optString(ILjava/lang/String;)Ljava/lang/String;

    move-result-object v3

    invoke-static {v3}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->codenameOrNull(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v4

    if-nez v4, :cond_2f

    goto :goto_56

    :cond_2f
    invoke-virtual {p0, v3, v2}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v2

    invoke-virtual {v2}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object v2

    if-eqz p2, :cond_43

    invoke-static {v2}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->validSdk(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v2

    if-eqz v2, :cond_55

    invoke-interface {p1, v4, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    goto :goto_55

    :cond_43
    invoke-virtual {v2}, Ljava/lang/String;->isEmpty()Z

    move-result v3

    if-nez v3, :cond_55

    const/16 v3, 0x28

    invoke-static {v2, v3}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->isSafeDeviceValue(Ljava/lang/String;I)Z

    move-result v3

    if-eqz v3, :cond_55

    invoke-interface {p1, v4, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    goto :goto_56

    :cond_55
    :goto_55
    nop

    :goto_56
    add-int/lit8 v1, v1, 0x1

    goto :goto_14

    :cond_59
    return-object p1
.end method

.method public static recommendedProfile()Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;
    .locals 1

    sget-object v0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->RECOMMENDED_PROFILE:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;

    return-object v0
.end method

.method private static request(Ljava/lang/String;)Ljava/lang/String;
    .locals 8
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Ljava/lang/Exception;
        }
    .end annotation

    new-instance v0, Ljava/net/URL;

    invoke-direct {v0, p0}, Ljava/net/URL;-><init>(Ljava/lang/String;)V

    invoke-static {v0}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->checkUrl(Ljava/net/URL;)V

    invoke-virtual {v0}, Ljava/net/URL;->openConnection()Ljava/net/URLConnection;

    move-result-object p0

    check-cast p0, Ljava/net/HttpURLConnection;

    const/4 v0, 0x0

    :try_start_f
    invoke-virtual {p0, v0}, Ljava/net/HttpURLConnection;->setInstanceFollowRedirects(Z)V

    const/16 v1, 0x3a98

    invoke-virtual {p0, v1}, Ljava/net/HttpURLConnection;->setConnectTimeout(I)V

    invoke-virtual {p0, v1}, Ljava/net/HttpURLConnection;->setReadTimeout(I)V

    const-string v1, "User-Agent"

    const-string v2, "UN1CA-PixelCatalog/1.0"

    invoke-virtual {p0, v1, v2}, Ljava/net/HttpURLConnection;->setRequestProperty(Ljava/lang/String;Ljava/lang/String;)V

    const-string v1, "Accept"

    const-string v2, "application/json"

    invoke-virtual {p0, v1, v2}, Ljava/net/HttpURLConnection;->setRequestProperty(Ljava/lang/String;Ljava/lang/String;)V

    invoke-virtual {p0}, Ljava/net/HttpURLConnection;->getResponseCode()I

    move-result v1

    const/16 v2, 0xc8

    if-ne v1, v2, :cond_8c

    invoke-virtual {p0}, Ljava/net/HttpURLConnection;->getInputStream()Ljava/io/InputStream;

    move-result-object v1
    :try_end_34
    .catchall {:try_start_f .. :try_end_34} :catchall_a5

    :try_start_34
    new-instance v2, Ljava/io/ByteArrayOutputStream;

    invoke-direct {v2}, Ljava/io/ByteArrayOutputStream;-><init>()V
    :try_end_39
    .catchall {:try_start_34 .. :try_end_39} :catchall_80

    const/16 v3, 0x1000

    :try_start_3b
    new-array v4, v3, [B

    :goto_3d
    invoke-virtual {v2}, Ljava/io/ByteArrayOutputStream;->size()I

    move-result v5

    const/high16 v6, 0x100000

    sub-int/2addr v6, v5

    add-int/lit8 v5, v6, 0x1

    invoke-static {v3, v5}, Ljava/lang/Math;->min(II)I

    move-result v5

    invoke-virtual {v1, v4, v0, v5}, Ljava/io/InputStream;->read([BII)I

    move-result v5

    const/4 v7, -0x1

    if-ne v5, v7, :cond_68

    new-instance v0, Ljava/lang/String;

    invoke-virtual {v2}, Ljava/io/ByteArrayOutputStream;->toByteArray()[B

    move-result-object v3

    sget-object v4, Ljava/nio/charset/StandardCharsets;->UTF_8:Ljava/nio/charset/Charset;

    invoke-direct {v0, v3, v4}, Ljava/lang/String;-><init>([BLjava/nio/charset/Charset;)V
    :try_end_5c
    .catchall {:try_start_3b .. :try_end_5c} :catchall_76

    :try_start_5c
    invoke-virtual {v2}, Ljava/io/ByteArrayOutputStream;->close()V
    :try_end_5f
    .catchall {:try_start_5c .. :try_end_5f} :catchall_80

    if-eqz v1, :cond_64

    :try_start_61
    invoke-virtual {v1}, Ljava/io/InputStream;->close()V
    :try_end_64
    .catchall {:try_start_61 .. :try_end_64} :catchall_a5

    :cond_64
    invoke-virtual {p0}, Ljava/net/HttpURLConnection;->disconnect()V

    return-object v0

    :cond_68
    if-gt v5, v6, :cond_6e

    :try_start_6a
    invoke-virtual {v2, v4, v0, v5}, Ljava/io/ByteArrayOutputStream;->write([BII)V

    goto :goto_3d

    :cond_6e
    new-instance v0, Ljava/io/IOException;

    const-string v3, "catalog too large"

    invoke-direct {v0, v3}, Ljava/io/IOException;-><init>(Ljava/lang/String;)V

    throw v0
    :try_end_76
    .catchall {:try_start_6a .. :try_end_76} :catchall_76

    :catchall_76
    move-exception v0

    :try_start_77
    invoke-virtual {v2}, Ljava/io/ByteArrayOutputStream;->close()V
    :try_end_7a
    .catchall {:try_start_77 .. :try_end_7a} :catchall_7b

    goto :goto_7f

    :catchall_7b
    move-exception v2

    :try_start_7c
    invoke-virtual {v0, v2}, Ljava/lang/Throwable;->addSuppressed(Ljava/lang/Throwable;)V

    :goto_7f
    throw v0
    :try_end_80
    .catchall {:try_start_7c .. :try_end_80} :catchall_80

    :catchall_80
    move-exception v0

    if-eqz v1, :cond_8b

    :try_start_83
    invoke-virtual {v1}, Ljava/io/InputStream;->close()V
    :try_end_86
    .catchall {:try_start_83 .. :try_end_86} :catchall_87

    goto :goto_8b

    :catchall_87
    move-exception v1

    :try_start_88
    invoke-virtual {v0, v1}, Ljava/lang/Throwable;->addSuppressed(Ljava/lang/Throwable;)V

    :cond_8b
    :goto_8b
    throw v0

    :cond_8c
    new-instance v0, Ljava/io/IOException;

    new-instance v2, Ljava/lang/StringBuilder;

    invoke-direct {v2}, Ljava/lang/StringBuilder;-><init>()V

    const-string v3, "HTTP error "

    invoke-virtual {v2, v3}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v2

    invoke-virtual {v2, v1}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;

    move-result-object v1

    invoke-virtual {v1}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v1

    invoke-direct {v0, v1}, Ljava/io/IOException;-><init>(Ljava/lang/String;)V

    throw v0
    :try_end_a5
    .catchall {:try_start_88 .. :try_end_a5} :catchall_a5

    :catchall_a5
    move-exception v0

    invoke-virtual {p0}, Ljava/net/HttpURLConnection;->disconnect()V

    throw v0
.end method

.method private static validSdk(Ljava/lang/String;)Ljava/lang/String;
    .locals 2

    const/4 v0, 0x0

    if-nez p0, :cond_4

    return-object v0

    :cond_4
    invoke-virtual {p0}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object p0

    const-string v1, "\\d{1,3}"

    invoke-virtual {p0, v1}, Ljava/lang/String;->matches(Ljava/lang/String;)Z

    move-result v1

    if-eqz v1, :cond_11

    move-object v0, p0

    :cond_11
    return-object v0
.end method


# virtual methods
.method public discover()Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;
    .locals 2
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Ljava/lang/Exception;
        }
    .end annotation

    iget-object v0, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->source:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Source;

    const-string v1, "https://raw.githubusercontent.com/PixelOS-External/pixel_catalog/main/catalog.json"

    invoke-interface {v0, v1}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Source;->get(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    if-eqz v0, :cond_f

    invoke-static {v0}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->parseCatalog(Ljava/lang/String;)Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;

    move-result-object v0

    return-object v0

    :cond_f
    new-instance v0, Ljava/io/IOException;

    const-string v1, "Empty Pixel catalog"

    invoke-direct {v0, v1}, Ljava/io/IOException;-><init>(Ljava/lang/String;)V

    throw v0
.end method

.method public download(Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;Ljava/lang/String;)Lorg/json/JSONObject;
    .locals 4
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Ljava/lang/Exception;
        }
    .end annotation

    if-eqz p1, :cond_e4

    if-eqz p2, :cond_e4

    iget-object v0, p1, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->profiles:Ljava/util/List;

    invoke-interface {v0, p2}, Ljava/util/List;->contains(Ljava/lang/Object;)Z

    move-result v0

    if-eqz v0, :cond_e4

    iget-object v0, p2, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->brand:Ljava/lang/String;

    const-string v1, ""

    if-nez v0, :cond_14

    move-object v0, v1

    goto :goto_16

    :cond_14
    iget-object v0, p2, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->brand:Ljava/lang/String;

    :goto_16
    invoke-virtual {v0}, Ljava/lang/String;->isEmpty()Z

    move-result v2

    if-eqz v2, :cond_1d

    goto :goto_3e

    :cond_1d
    const/4 v1, 0x0

    const/4 v2, 0x1

    invoke-virtual {v0, v1, v2}, Ljava/lang/String;->substring(II)Ljava/lang/String;

    move-result-object v1

    sget-object v3, Ljava/util/Locale;->US:Ljava/util/Locale;

    invoke-virtual {v1, v3}, Ljava/lang/String;->toUpperCase(Ljava/util/Locale;)Ljava/lang/String;

    move-result-object v1

    invoke-virtual {v0, v2}, Ljava/lang/String;->substring(I)Ljava/lang/String;

    move-result-object v2

    new-instance v3, Ljava/lang/StringBuilder;

    invoke-direct {v3}, Ljava/lang/StringBuilder;-><init>()V

    invoke-virtual {v3, v1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    invoke-virtual {v1, v2}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    invoke-virtual {v1}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v1

    :goto_3e
    new-instance v2, Lorg/json/JSONObject;

    invoke-direct {v2}, Lorg/json/JSONObject;-><init>()V

    const-string v3, "MANUFACTURER"

    invoke-virtual {v2, v3, v1}, Lorg/json/JSONObject;->put(Ljava/lang/String;Ljava/lang/Object;)Lorg/json/JSONObject;

    const-string v1, "BRAND"

    invoke-virtual {v2, v1, v0}, Lorg/json/JSONObject;->put(Ljava/lang/String;Ljava/lang/Object;)Lorg/json/JSONObject;

    const-string v0, "MODEL"

    iget-object v1, p2, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->model:Ljava/lang/String;

    invoke-virtual {v2, v0, v1}, Lorg/json/JSONObject;->put(Ljava/lang/String;Ljava/lang/Object;)Lorg/json/JSONObject;

    const-string v0, "PRODUCT"

    iget-object v1, p2, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->product:Ljava/lang/String;

    invoke-virtual {v2, v0, v1}, Lorg/json/JSONObject;->put(Ljava/lang/String;Ljava/lang/Object;)Lorg/json/JSONObject;

    const-string v0, "DEVICE"

    iget-object v1, p2, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->device:Ljava/lang/String;

    invoke-virtual {v2, v0, v1}, Lorg/json/JSONObject;->put(Ljava/lang/String;Ljava/lang/Object;)Lorg/json/JSONObject;

    const-string v0, "FINGERPRINT"

    iget-object v1, p2, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->fingerprint:Ljava/lang/String;

    invoke-virtual {v2, v0, v1}, Lorg/json/JSONObject;->put(Ljava/lang/String;Ljava/lang/Object;)Lorg/json/JSONObject;

    iget-object v0, p2, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->securityPatch:Ljava/lang/String;

    if-eqz v0, :cond_7c

    iget-object v0, p2, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->securityPatch:Ljava/lang/String;

    invoke-virtual {v0}, Ljava/lang/String;->isEmpty()Z

    move-result v0

    if-nez v0, :cond_7c

    const-string v0, "SECURITY_PATCH"

    iget-object v1, p2, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->securityPatch:Ljava/lang/String;

    invoke-virtual {v2, v0, v1}, Lorg/json/JSONObject;->put(Ljava/lang/String;Ljava/lang/Object;)Lorg/json/JSONObject;

    :cond_7c
    iget-object v0, p2, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->initialSdk:Ljava/lang/String;

    const-string v1, "\\d{1,3}"

    if-eqz v0, :cond_88

    invoke-virtual {v0, v1}, Ljava/lang/String;->matches(Ljava/lang/String;)Z

    move-result v3

    if-nez v3, :cond_92

    :cond_88
    iget-object v0, p1, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->initialSdk:Ljava/util/Map;

    iget-object v3, p2, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->device:Ljava/lang/String;

    invoke-interface {v0, v3}, Ljava/util/Map;->get(Ljava/lang/Object;)Ljava/lang/Object;

    move-result-object v0

    check-cast v0, Ljava/lang/String;

    :cond_92
    if-nez v0, :cond_96

    iget-object v0, p1, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->defaultInitialSdk:Ljava/lang/String;

    :cond_96
    if-eqz v0, :cond_a3

    invoke-virtual {v0, v1}, Ljava/lang/String;->matches(Ljava/lang/String;)Z

    move-result p1

    if-eqz p1, :cond_a3

    const-string p1, "FIRST_API_LEVEL"

    invoke-virtual {v2, p1, v0}, Lorg/json/JSONObject;->put(Ljava/lang/String;Ljava/lang/Object;)Lorg/json/JSONObject;

    :cond_a3
    iget-object p1, p2, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->buildId:Ljava/lang/String;

    if-eqz p1, :cond_d5

    iget-object p1, p2, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->buildId:Ljava/lang/String;

    invoke-virtual {p1}, Ljava/lang/String;->isEmpty()Z

    move-result p1

    if-nez p1, :cond_d5

    iget-object p1, p2, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->model:Ljava/lang/String;

    iget-object p2, p2, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->buildId:Ljava/lang/String;

    new-instance v0, Ljava/lang/StringBuilder;

    invoke-direct {v0}, Ljava/lang/StringBuilder;-><init>()V

    invoke-virtual {v0, p1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object p1

    const-string v0, " ("

    invoke-virtual {p1, v0}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object p1

    invoke-virtual {p1, p2}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object p1

    const-string p2, ")"

    invoke-virtual {p1, p2}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object p1

    invoke-virtual {p1}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object p1

    const-string p2, "VERSION"

    invoke-virtual {v2, p2, p1}, Lorg/json/JSONObject;->put(Ljava/lang/String;Ljava/lang/Object;)Lorg/json/JSONObject;

    :cond_d5
    invoke-virtual {v2}, Lorg/json/JSONObject;->toString()Ljava/lang/String;

    move-result-object p1

    sget-object p2, Ljava/nio/charset/StandardCharsets;->UTF_8:Ljava/nio/charset/Charset;

    invoke-virtual {p1, p2}, Ljava/lang/String;->getBytes(Ljava/nio/charset/Charset;)[B

    move-result-object p1

    invoke-static {p1, p3}, Lio/mesalabs/unica/settings/pif/PifImport;->normalizeJson([BLjava/lang/String;)Lorg/json/JSONObject;

    move-result-object p1

    return-object p1

    :cond_e4
    new-instance p1, Ljava/lang/IllegalArgumentException;

    const-string p2, "Invalid device selection"

    invoke-direct {p1, p2}, Ljava/lang/IllegalArgumentException;-><init>(Ljava/lang/String;)V

    throw p1
.end method
