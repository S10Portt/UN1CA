.class public final Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;
.super Ljava/lang/Object;
.source "PixelBetaFetcher.java"


# annotations
.annotation system Ldalvik/annotation/MemberClasses;
    value = {
        Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;,
        Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;,
        Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Source;
    }
.end annotation


# static fields
.field static final GOOGLE:Ljava/lang/String; = "https://developer.android.com"


# instance fields
.field private final source:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Source;


# direct methods
.method public static synthetic $r8$lambda$aaJ2ccMU1uRL4Bp0yPw_LV4-f8M(Ljava/lang/String;ZLjava/lang/String;)Ljava/lang/String;
    .locals 0

    invoke-static {p0, p1, p2}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->request(Ljava/lang/String;ZLjava/lang/String;)Ljava/lang/String;

    move-result-object p0

    return-object p0
.end method

.method public constructor <init>()V
    .locals 1

    new-instance v0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$$ExternalSyntheticLambda4;

    invoke-direct {v0}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$$ExternalSyntheticLambda4;-><init>()V

    invoke-direct {p0, v0}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;-><init>(Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Source;)V

    return-void
.end method

.method public constructor <init>(Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Source;)V
    .locals 0

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    iput-object p1, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->source:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Source;

    return-void
.end method

.method static betaOtaPages(Ljava/lang/String;I)Ljava/util/List;
    .locals 7
    .annotation system Ldalvik/annotation/Signature;
        value = {
            "(",
            "Ljava/lang/String;",
            "I)",
            "Ljava/util/List<",
            "Ljava/lang/String;",
            ">;"
        }
    .end annotation

    new-instance v0, Ljava/util/ArrayList;

    invoke-direct {v0}, Ljava/util/ArrayList;-><init>()V

    new-instance v1, Ljava/lang/StringBuilder;

    invoke-direct {v1}, Ljava/lang/StringBuilder;-><init>()V

    const-string v2, "href=\"(?:https://developer\\.android\\.com)?(/about/versions/"

    invoke-virtual {v1, v2}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    invoke-virtual {v1, p1}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;

    move-result-object v1

    const-string v2, "/qpr(\\d+)/download-ota)\""

    invoke-virtual {v1, v2}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    invoke-virtual {v1}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v1

    invoke-static {v1, p0}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->match(Ljava/lang/String;Ljava/lang/String;)Ljava/util/regex/Matcher;

    move-result-object p0

    new-instance v1, Ljava/util/TreeMap;

    invoke-static {}, Ljava/util/Collections;->reverseOrder()Ljava/util/Comparator;

    move-result-object v2

    invoke-direct {v1, v2}, Ljava/util/TreeMap;-><init>(Ljava/util/Comparator;)V

    :goto_2b
    invoke-virtual {p0}, Ljava/util/regex/Matcher;->find()Z

    move-result v2

    if-eqz v2, :cond_47

    const/4 v2, 0x2

    invoke-virtual {p0, v2}, Ljava/util/regex/Matcher;->group(I)Ljava/lang/String;

    move-result-object v2

    invoke-static {v2}, Ljava/lang/Integer;->parseInt(Ljava/lang/String;)I

    move-result v2

    invoke-static {v2}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v2

    const/4 v3, 0x1

    invoke-virtual {p0, v3}, Ljava/util/regex/Matcher;->group(I)Ljava/lang/String;

    move-result-object v3

    invoke-virtual {v1, v2, v3}, Ljava/util/TreeMap;->putIfAbsent(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    goto :goto_2b

    :cond_47
    invoke-virtual {v1}, Ljava/util/TreeMap;->isEmpty()Z

    move-result p0

    const-string v2, "/download-ota"

    const-string v3, "/about/versions/"

    if-nez p0, :cond_84

    invoke-virtual {v1}, Ljava/util/TreeMap;->firstKey()Ljava/lang/Object;

    move-result-object p0

    check-cast p0, Ljava/lang/Integer;

    invoke-virtual {p0}, Ljava/lang/Integer;->intValue()I

    move-result p0

    add-int/lit8 v4, p0, 0x2

    :goto_5d
    if-le v4, p0, :cond_84

    new-instance v5, Ljava/lang/StringBuilder;

    invoke-direct {v5}, Ljava/lang/StringBuilder;-><init>()V

    invoke-virtual {v5, v3}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v5

    invoke-virtual {v5, p1}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;

    move-result-object v5

    const-string v6, "/qpr"

    invoke-virtual {v5, v6}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v5

    invoke-virtual {v5, v4}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;

    move-result-object v5

    invoke-virtual {v5, v2}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v5

    invoke-virtual {v5}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v5

    invoke-interface {v0, v5}, Ljava/util/List;->add(Ljava/lang/Object;)Z

    add-int/lit8 v4, v4, -0x1

    goto :goto_5d

    :cond_84
    invoke-virtual {v1}, Ljava/util/TreeMap;->values()Ljava/util/Collection;

    move-result-object p0

    invoke-interface {v0, p0}, Ljava/util/List;->addAll(Ljava/util/Collection;)Z

    new-instance p0, Ljava/lang/StringBuilder;

    invoke-direct {p0}, Ljava/lang/StringBuilder;-><init>()V

    invoke-virtual {p0, v3}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object p0

    invoke-virtual {p0, p1}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;

    move-result-object p0

    invoke-virtual {p0, v2}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object p0

    invoke-virtual {p0}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object p0

    invoke-interface {v0, p0}, Ljava/util/List;->contains(Ljava/lang/Object;)Z

    move-result p1

    if-nez p1, :cond_a9

    invoke-interface {v0, p0}, Ljava/util/List;->add(Ljava/lang/Object;)Z

    :cond_a9
    return-object v0
.end method

.method static canaryPages(Ljava/lang/String;I)Ljava/util/List;
    .locals 3
    .annotation system Ldalvik/annotation/Signature;
        value = {
            "(",
            "Ljava/lang/String;",
            "I)",
            "Ljava/util/List<",
            "Ljava/lang/String;",
            ">;"
        }
    .end annotation

    new-instance v0, Ljava/lang/StringBuilder;

    invoke-direct {v0}, Ljava/lang/StringBuilder;-><init>()V

    const-string v1, "href=\"(?:https://developer\\.android\\.com)?(/about/versions/"

    invoke-virtual {v0, v1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v0

    invoke-virtual {v0, p1}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;

    move-result-object p1

    const-string v0, "(?:/qpr(\\d+))?/download(?:-ota)?)\""

    invoke-virtual {p1, v0}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object p1

    invoke-virtual {p1}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object p1

    invoke-static {p1, p0}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->match(Ljava/lang/String;Ljava/lang/String;)Ljava/util/regex/Matcher;

    move-result-object p0

    nop

    new-instance p1, Ljava/util/ArrayList;

    invoke-direct {p1}, Ljava/util/ArrayList;-><init>()V

    const/4 v0, -0x1

    :goto_24
    invoke-virtual {p0}, Ljava/util/regex/Matcher;->find()Z

    move-result v1

    if-eqz v1, :cond_57

    const/4 v1, 0x2

    invoke-virtual {p0, v1}, Ljava/util/regex/Matcher;->group(I)Ljava/lang/String;

    move-result-object v2

    if-nez v2, :cond_33

    const/4 v1, 0x0

    goto :goto_3b

    :cond_33
    invoke-virtual {p0, v1}, Ljava/util/regex/Matcher;->group(I)Ljava/lang/String;

    move-result-object v1

    invoke-static {v1}, Ljava/lang/Integer;->parseInt(Ljava/lang/String;)I

    move-result v1

    :goto_3b
    if-le v1, v0, :cond_42

    nop

    invoke-interface {p1}, Ljava/util/List;->clear()V

    move v0, v1

    :cond_42
    if-ne v1, v0, :cond_56

    const/4 v1, 0x1

    invoke-virtual {p0, v1}, Ljava/util/regex/Matcher;->group(I)Ljava/lang/String;

    move-result-object v2

    invoke-interface {p1, v2}, Ljava/util/List;->contains(Ljava/lang/Object;)Z

    move-result v2

    if-nez v2, :cond_56

    invoke-virtual {p0, v1}, Ljava/util/regex/Matcher;->group(I)Ljava/lang/String;

    move-result-object v1

    invoke-interface {p1, v1}, Ljava/util/List;->add(Ljava/lang/Object;)Z

    :cond_56
    goto :goto_24

    :cond_57
    new-instance p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$$ExternalSyntheticLambda5;

    invoke-direct {p0}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$$ExternalSyntheticLambda5;-><init>()V

    invoke-static {p0}, Ljava/util/Comparator;->comparing(Ljava/util/function/Function;)Ljava/util/Comparator;

    move-result-object p0

    invoke-interface {p1, p0}, Ljava/util/List;->sort(Ljava/util/Comparator;)V

    return-object p1
.end method

.method public static checkUrl(Ljava/net/URL;Z)V
    .locals 5
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Ljava/io/IOException;
        }
    .end annotation

    new-instance v0, Ljava/util/HashSet;

    const-string v1, "developer.android.com"

    const-string v2, "flash.android.com"

    const-string v3, "content-flashstation-pa.googleapis.com"

    const-string v4, "dl.google.com"

    filled-new-array {v1, v2, v3, v4}, [Ljava/lang/String;

    move-result-object v1

    invoke-static {v1}, Ljava/util/Arrays;->asList([Ljava/lang/Object;)Ljava/util/List;

    move-result-object v1

    invoke-direct {v0, v1}, Ljava/util/HashSet;-><init>(Ljava/util/Collection;)V

    const-string v1, "https"

    invoke-virtual {p0}, Ljava/net/URL;->getProtocol()Ljava/lang/String;

    move-result-object v2

    invoke-virtual {v1, v2}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v1

    if-eqz v1, :cond_4b

    invoke-virtual {p0}, Ljava/net/URL;->getHost()Ljava/lang/String;

    move-result-object v1

    invoke-interface {v0, v1}, Ljava/util/Set;->contains(Ljava/lang/Object;)Z

    move-result v0

    if-eqz v0, :cond_4b

    invoke-virtual {p0}, Ljava/net/URL;->getUserInfo()Ljava/lang/String;

    move-result-object v0

    if-nez v0, :cond_4b

    invoke-virtual {p0}, Ljava/net/URL;->getPort()I

    move-result v0

    const/4 v1, -0x1

    if-eq v0, v1, :cond_40

    invoke-virtual {p0}, Ljava/net/URL;->getPort()I

    move-result v0

    const/16 v1, 0x1bb

    if-ne v0, v1, :cond_4b

    :cond_40
    invoke-virtual {p0}, Ljava/net/URL;->getHost()Ljava/lang/String;

    move-result-object p0

    invoke-virtual {v4, p0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-ne p1, p0, :cond_4b

    return-void

    :cond_4b
    new-instance p0, Ljava/io/IOException;

    const-string p1, "Disallowed download URL"

    invoke-direct {p0, p1}, Ljava/io/IOException;-><init>(Ljava/lang/String;)V

    throw p0
.end method

.method static flashApiKey(Ljava/lang/String;)Ljava/lang/String;
    .locals 3
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Ljava/io/IOException;
        }
    .end annotation

    const-string v0, "data-client-config=\"([^\"]*)\""

    invoke-static {v0, p0}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->match(Ljava/lang/String;Ljava/lang/String;)Ljava/util/regex/Matcher;

    move-result-object v0

    :goto_6
    invoke-virtual {v0}, Ljava/util/regex/Matcher;->find()Z

    move-result v1

    const-string v2, "AIza[0-9A-Za-z_-]{35}"

    if-eqz v1, :cond_23

    const/4 v1, 0x1

    invoke-virtual {v0, v1}, Ljava/util/regex/Matcher;->group(I)Ljava/lang/String;

    move-result-object v1

    invoke-static {v2, v1}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->match(Ljava/lang/String;Ljava/lang/String;)Ljava/util/regex/Matcher;

    move-result-object v1

    invoke-virtual {v1}, Ljava/util/regex/Matcher;->find()Z

    move-result v2

    if-eqz v2, :cond_22

    invoke-virtual {v1}, Ljava/util/regex/Matcher;->group()Ljava/lang/String;

    move-result-object p0

    return-object p0

    :cond_22
    goto :goto_6

    :cond_23
    invoke-static {v2, p0}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->match(Ljava/lang/String;Ljava/lang/String;)Ljava/util/regex/Matcher;

    move-result-object p0

    invoke-virtual {p0}, Ljava/util/regex/Matcher;->find()Z

    move-result v0

    if-eqz v0, :cond_32

    invoke-virtual {p0}, Ljava/util/regex/Matcher;->group()Ljava/lang/String;

    move-result-object p0

    return-object p0

    :cond_32
    new-instance p0, Ljava/io/IOException;

    const-string v0, "Could not extract Android Flash Tool API key"

    invoke-direct {p0, v0}, Ljava/io/IOException;-><init>(Ljava/lang/String;)V

    throw p0
.end method

.method static fromCanary(Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;Ljava/lang/String;)Ljava/lang/String;
    .locals 9
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Ljava/lang/Exception;
        }
    .end annotation

    new-instance v0, Lorg/json/JSONObject;

    invoke-direct {v0, p1}, Lorg/json/JSONObject;-><init>(Ljava/lang/String;)V

    const-string p1, "flashstationBuild"

    invoke-virtual {v0, p1}, Lorg/json/JSONObject;->getJSONArray(Ljava/lang/String;)Lorg/json/JSONArray;

    move-result-object p1

    nop

    nop

    const/4 v0, 0x0

    const-wide/16 v1, -0x1

    const/4 v3, 0x0

    :goto_11
    invoke-virtual {p1}, Lorg/json/JSONArray;->length()I

    move-result v4

    const-string v5, "buildId"

    const-string v6, "releaseCandidateName"

    const-string v7, "previewMetadata"

    if-ge v3, v4, :cond_5a

    invoke-virtual {p1, v3}, Lorg/json/JSONArray;->optJSONObject(I)Lorg/json/JSONObject;

    move-result-object v4

    if-nez v4, :cond_24

    goto :goto_57

    :cond_24
    invoke-virtual {v4, v7}, Lorg/json/JSONObject;->optJSONObject(Ljava/lang/String;)Lorg/json/JSONObject;

    move-result-object v7

    if-eqz v7, :cond_57

    const-string v8, "canary"

    invoke-virtual {v7, v8}, Lorg/json/JSONObject;->optBoolean(Ljava/lang/String;)Z

    move-result v7

    if-nez v7, :cond_33

    goto :goto_57

    :cond_33
    invoke-virtual {v4, v6}, Lorg/json/JSONObject;->optString(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v6

    invoke-virtual {v4, v5}, Lorg/json/JSONObject;->optString(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v5

    const-string v7, "[A-Za-z0-9.]{1,80}"

    invoke-virtual {v6, v7}, Ljava/lang/String;->matches(Ljava/lang/String;)Z

    move-result v6

    if-eqz v6, :cond_57

    const-string v6, "[0-9]{1,18}"

    invoke-virtual {v5, v6}, Ljava/lang/String;->matches(Ljava/lang/String;)Z

    move-result v6

    if-nez v6, :cond_4c

    goto :goto_57

    :cond_4c
    invoke-static {v5}, Ljava/lang/Long;->parseLong(Ljava/lang/String;)J

    move-result-wide v5

    cmp-long v7, v5, v1

    if-lez v7, :cond_57

    nop

    move-object v0, v4

    move-wide v1, v5

    :cond_57
    :goto_57
    add-int/lit8 v3, v3, 0x1

    goto :goto_11

    :cond_5a
    if-eqz v0, :cond_ec

    nop

    invoke-virtual {v0, v7}, Lorg/json/JSONObject;->getJSONObject(Ljava/lang/String;)Lorg/json/JSONObject;

    move-result-object p1

    const-string v1, "id"

    invoke-virtual {p1, v1}, Lorg/json/JSONObject;->optString(Ljava/lang/String;)Ljava/lang/String;

    move-result-object p1

    const-string v1, "canary-(\\d{4})(0[1-9]|1[0-2])(?:$|[^0-9])"

    invoke-static {v1, p1}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->match(Ljava/lang/String;Ljava/lang/String;)Ljava/util/regex/Matcher;

    move-result-object p1

    invoke-virtual {p1}, Ljava/util/regex/Matcher;->find()Z

    move-result v1

    if-eqz v1, :cond_e4

    const/4 v1, 0x1

    invoke-virtual {p1, v1}, Ljava/util/regex/Matcher;->group(I)Ljava/lang/String;

    move-result-object v1

    const/4 v2, 0x2

    invoke-virtual {p1, v2}, Ljava/util/regex/Matcher;->group(I)Ljava/lang/String;

    move-result-object p1

    new-instance v2, Ljava/lang/StringBuilder;

    invoke-direct {v2}, Ljava/lang/StringBuilder;-><init>()V

    invoke-virtual {v2, v1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    const-string v2, "-"

    invoke-virtual {v1, v2}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    invoke-virtual {v1, p1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object p1

    const-string v1, "-05"

    invoke-virtual {p1, v1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object p1

    invoke-virtual {p1}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object p1

    iget-object v1, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;->code:Ljava/lang/String;

    iget-object v2, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;->code:Ljava/lang/String;

    invoke-virtual {v0, v6}, Lorg/json/JSONObject;->getString(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v3

    invoke-virtual {v0, v5}, Lorg/json/JSONObject;->getString(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    new-instance v4, Ljava/lang/StringBuilder;

    invoke-direct {v4}, Ljava/lang/StringBuilder;-><init>()V

    const-string v5, "google/"

    invoke-virtual {v4, v5}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v4

    invoke-virtual {v4, v1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    const-string v4, "_beta/"

    invoke-virtual {v1, v4}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    invoke-virtual {v1, v2}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    const-string v2, ":CANARY/"

    invoke-virtual {v1, v2}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    invoke-virtual {v1, v3}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    const-string v2, "/"

    invoke-virtual {v1, v2}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    invoke-virtual {v1, v0}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v0

    const-string v1, ":user/release-keys"

    invoke-virtual {v0, v1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v0

    invoke-virtual {v0}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v0

    const-string v1, "32"

    invoke-static {p0, v0, p1, v1}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->json(Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object p0

    return-object p0

    :cond_e4
    new-instance p0, Ljava/io/IOException;

    const-string p1, "Could not parse Canary build date"

    invoke-direct {p0, p1}, Ljava/io/IOException;-><init>(Ljava/lang/String;)V

    throw p0

    :cond_ec
    new-instance p0, Ljava/io/IOException;

    const-string p1, "No Canary build available for selected device"

    invoke-direct {p0, p1}, Ljava/io/IOException;-><init>(Ljava/lang/String;)V

    throw p0
.end method

.method static fromOta(Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;Ljava/lang/String;)Ljava/lang/String;
    .locals 6
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Ljava/lang/Exception;
        }
    .end annotation

    const-string v0, "(?:^|[\\n\\r])post-build=([^\\r\\n]+)"

    invoke-static {v0, p1}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->match(Ljava/lang/String;Ljava/lang/String;)Ljava/util/regex/Matcher;

    move-result-object v0

    const-string v1, "(?:^|[\\n\\r])(?:post-)?security-patch-level=([^\\r\\n]+)"

    invoke-static {v1, p1}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->match(Ljava/lang/String;Ljava/lang/String;)Ljava/util/regex/Matcher;

    move-result-object p1

    invoke-virtual {v0}, Ljava/util/regex/Matcher;->find()Z

    move-result v1

    if-eqz v1, :cond_6d

    invoke-virtual {p1}, Ljava/util/regex/Matcher;->find()Z

    move-result v1

    if-eqz v1, :cond_6d

    const/4 v1, 0x1

    invoke-virtual {v0, v1}, Ljava/util/regex/Matcher;->group(I)Ljava/lang/String;

    move-result-object v0

    invoke-virtual {v0}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object v0

    iget-object v2, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;->code:Ljava/lang/String;

    iget-object v3, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;->code:Ljava/lang/String;

    new-instance v4, Ljava/lang/StringBuilder;

    invoke-direct {v4}, Ljava/lang/StringBuilder;-><init>()V

    const-string v5, "google/"

    invoke-virtual {v4, v5}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v4

    invoke-virtual {v4, v2}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v2

    const-string v4, "_beta/"

    invoke-virtual {v2, v4}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v2

    invoke-virtual {v2, v3}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v2

    const-string v3, ":"

    invoke-virtual {v2, v3}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v2

    invoke-virtual {v2}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v2

    invoke-virtual {v0, v2}, Ljava/lang/String;->startsWith(Ljava/lang/String;)Z

    move-result v2

    if-eqz v2, :cond_65

    const-string v2, ":user/release-keys"

    invoke-virtual {v0, v2}, Ljava/lang/String;->endsWith(Ljava/lang/String;)Z

    move-result v2

    if-eqz v2, :cond_65

    invoke-virtual {p1, v1}, Ljava/util/regex/Matcher;->group(I)Ljava/lang/String;

    move-result-object p1

    invoke-virtual {p1}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object p1

    const-string v1, "21"

    invoke-static {p0, v0, p1, v1}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->json(Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object p0

    return-object p0

    :cond_65
    new-instance p0, Ljava/io/IOException;

    const-string p1, "OTA fingerprint does not match selected device"

    invoke-direct {p0, p1}, Ljava/io/IOException;-><init>(Ljava/lang/String;)V

    throw p0

    :cond_6d
    new-instance p0, Ljava/io/IOException;

    const-string p1, "Could not parse OTA metadata"

    invoke-direct {p0, p1}, Ljava/io/IOException;-><init>(Ljava/lang/String;)V

    throw p0
.end method

.method private static json(Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;
    .locals 3
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Ljava/lang/Exception;
        }
    .end annotation

    new-instance v0, Lorg/json/JSONObject;

    invoke-direct {v0}, Lorg/json/JSONObject;-><init>()V

    const-string v1, "MANUFACTURER"

    const-string v2, "Google"

    invoke-virtual {v0, v1, v2}, Lorg/json/JSONObject;->put(Ljava/lang/String;Ljava/lang/Object;)Lorg/json/JSONObject;

    const-string v1, "BRAND"

    const-string v2, "google"

    invoke-virtual {v0, v1, v2}, Lorg/json/JSONObject;->put(Ljava/lang/String;Ljava/lang/Object;)Lorg/json/JSONObject;

    const-string v1, "MODEL"

    iget-object v2, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;->name:Ljava/lang/String;

    invoke-virtual {v0, v1, v2}, Lorg/json/JSONObject;->put(Ljava/lang/String;Ljava/lang/Object;)Lorg/json/JSONObject;

    iget-object v1, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;->code:Ljava/lang/String;

    new-instance v2, Ljava/lang/StringBuilder;

    invoke-direct {v2}, Ljava/lang/StringBuilder;-><init>()V

    invoke-virtual {v2, v1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    const-string v2, "_beta"

    invoke-virtual {v1, v2}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    invoke-virtual {v1}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v1

    const-string v2, "PRODUCT"

    invoke-virtual {v0, v2, v1}, Lorg/json/JSONObject;->put(Ljava/lang/String;Ljava/lang/Object;)Lorg/json/JSONObject;

    const-string v1, "DEVICE"

    iget-object v2, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;->code:Ljava/lang/String;

    invoke-virtual {v0, v1, v2}, Lorg/json/JSONObject;->put(Ljava/lang/String;Ljava/lang/Object;)Lorg/json/JSONObject;

    const-string v1, "FINGERPRINT"

    invoke-virtual {v0, v1, p1}, Lorg/json/JSONObject;->put(Ljava/lang/String;Ljava/lang/Object;)Lorg/json/JSONObject;

    const-string p1, "SECURITY_PATCH"

    invoke-virtual {v0, p1, p2}, Lorg/json/JSONObject;->put(Ljava/lang/String;Ljava/lang/Object;)Lorg/json/JSONObject;

    iget-object p0, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;->code:Ljava/lang/String;

    invoke-static {p0, p3}, Lio/mesalabs/unica/settings/pif/PixelProfiles;->initialSdk(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object p0

    const-string p1, "FIRST_API_LEVEL"

    invoke-virtual {v0, p1, p0}, Lorg/json/JSONObject;->put(Ljava/lang/String;Ljava/lang/Object;)Lorg/json/JSONObject;

    invoke-virtual {v0}, Lorg/json/JSONObject;->toString()Ljava/lang/String;

    move-result-object p0

    return-object p0
.end method

.method static synthetic lambda$canaryPages$2(Ljava/lang/String;)Ljava/lang/Boolean;
    .locals 1

    const-string v0, "-ota"

    invoke-virtual {p0, v0}, Ljava/lang/String;->endsWith(Ljava/lang/String;)Z

    move-result p0

    xor-int/lit8 p0, p0, 0x1

    invoke-static {p0}, Ljava/lang/Boolean;->valueOf(Z)Ljava/lang/Boolean;

    move-result-object p0

    return-object p0
.end method

.method static synthetic lambda$discover$0(Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;)Ljava/lang/Boolean;
    .locals 1

    const-string v0, "bluejay"

    iget-object p0, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;->code:Ljava/lang/String;

    invoke-virtual {v0, p0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    xor-int/lit8 p0, p0, 0x1

    invoke-static {p0}, Ljava/lang/Boolean;->valueOf(Z)Ljava/lang/Boolean;

    move-result-object p0

    return-object p0
.end method

.method static synthetic lambda$discover$1(Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;)Ljava/lang/String;
    .locals 0

    iget-object p0, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;->name:Ljava/lang/String;

    return-object p0
.end method

.method static synthetic lambda$parseDevices$3(Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;)Ljava/lang/Boolean;
    .locals 1

    const-string v0, "bluejay"

    iget-object p0, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;->code:Ljava/lang/String;

    invoke-virtual {v0, p0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    xor-int/lit8 p0, p0, 0x1

    invoke-static {p0}, Ljava/lang/Boolean;->valueOf(Z)Ljava/lang/Boolean;

    move-result-object p0

    return-object p0
.end method

.method static synthetic lambda$parseDevices$4(Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;)Ljava/lang/String;
    .locals 0

    iget-object p0, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;->name:Ljava/lang/String;

    return-object p0
.end method

.method private static match(Ljava/lang/String;Ljava/lang/String;)Ljava/util/regex/Matcher;
    .locals 1

    const/16 v0, 0x20

    invoke-static {p0, v0}, Ljava/util/regex/Pattern;->compile(Ljava/lang/String;I)Ljava/util/regex/Pattern;

    move-result-object p0

    invoke-virtual {p0, p1}, Ljava/util/regex/Pattern;->matcher(Ljava/lang/CharSequence;)Ljava/util/regex/Matcher;

    move-result-object p0

    return-object p0
.end method

.method static parseDevices(Ljava/lang/String;Z)Ljava/util/List;
    .locals 11
    .annotation system Ldalvik/annotation/Signature;
        value = {
            "(",
            "Ljava/lang/String;",
            "Z)",
            "Ljava/util/List<",
            "Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;",
            ">;"
        }
    .end annotation

    new-instance v0, Ljava/util/LinkedHashMap;

    invoke-direct {v0}, Ljava/util/LinkedHashMap;-><init>()V

    new-instance v1, Ljava/util/HashMap;

    invoke-direct {v1}, Ljava/util/HashMap;-><init>()V

    const-string v2, "href=\"(https://dl\\.google\\.com/[^\"]*ota/([a-z0-9]+)_beta[^\"]*)\""

    invoke-static {v2, p0}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->match(Ljava/lang/String;Ljava/lang/String;)Ljava/util/regex/Matcher;

    move-result-object v2

    :goto_10
    invoke-virtual {v2}, Ljava/util/regex/Matcher;->find()Z

    move-result v3

    const-string v4, "&"

    const-string v5, "&amp;"

    const/4 v6, 0x2

    const/4 v7, 0x1

    if-eqz v3, :cond_2c

    invoke-virtual {v2, v6}, Ljava/util/regex/Matcher;->group(I)Ljava/lang/String;

    move-result-object v3

    invoke-virtual {v2, v7}, Ljava/util/regex/Matcher;->group(I)Ljava/lang/String;

    move-result-object v6

    invoke-virtual {v6, v5, v4}, Ljava/lang/String;->replace(Ljava/lang/CharSequence;Ljava/lang/CharSequence;)Ljava/lang/String;

    move-result-object v4

    invoke-interface {v1, v3, v4}, Ljava/util/Map;->putIfAbsent(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    goto :goto_10

    :cond_2c
    const-string v2, "<tr\\b[^>]*id=\"([a-z0-9_]+)\"[^>]*>(.*?)</tr>"

    invoke-static {v2, p0}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->match(Ljava/lang/String;Ljava/lang/String;)Ljava/util/regex/Matcher;

    move-result-object p0

    :cond_32
    :goto_32
    invoke-virtual {p0}, Ljava/util/regex/Matcher;->find()Z

    move-result v2

    if-eqz v2, :cond_98

    invoke-virtual {p0, v7}, Ljava/util/regex/Matcher;->group(I)Ljava/lang/String;

    move-result-object v2

    const-string v3, "<td[^>]*>(.*?)</td>"

    invoke-virtual {p0, v6}, Ljava/util/regex/Matcher;->group(I)Ljava/lang/String;

    move-result-object v8

    invoke-static {v3, v8}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->match(Ljava/lang/String;Ljava/lang/String;)Ljava/util/regex/Matcher;

    move-result-object v3

    invoke-virtual {v3}, Ljava/util/regex/Matcher;->find()Z

    move-result v8

    if-nez v8, :cond_4d

    goto :goto_32

    :cond_4d
    invoke-virtual {v3, v7}, Ljava/util/regex/Matcher;->group(I)Ljava/lang/String;

    move-result-object v3

    const-string v8, "<[^>]+>"

    const-string v9, ""

    invoke-virtual {v3, v8, v9}, Ljava/lang/String;->replaceAll(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v3

    const-string v8, "&nbsp;"

    const-string v10, " "

    invoke-virtual {v3, v8, v10}, Ljava/lang/String;->replace(Ljava/lang/CharSequence;Ljava/lang/CharSequence;)Ljava/lang/String;

    move-result-object v3

    const-string v8, "&#39;"

    const-string v10, "\'"

    invoke-virtual {v3, v8, v10}, Ljava/lang/String;->replace(Ljava/lang/CharSequence;Ljava/lang/CharSequence;)Ljava/lang/String;

    move-result-object v3

    invoke-virtual {v3, v5, v4}, Ljava/lang/String;->replace(Ljava/lang/CharSequence;Ljava/lang/CharSequence;)Ljava/lang/String;

    move-result-object v3

    invoke-virtual {v3}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object v3

    const-string v8, "Pixel "

    invoke-virtual {v3, v8}, Ljava/lang/String;->startsWith(Ljava/lang/String;)Z

    move-result v8

    if-eqz v8, :cond_32

    invoke-virtual {v3}, Ljava/lang/String;->length()I

    move-result v8

    const/16 v10, 0x64

    if-le v8, v10, :cond_82

    goto :goto_32

    :cond_82
    nop

    if-nez p1, :cond_8f

    invoke-interface {v1, v2}, Ljava/util/Map;->get(Ljava/lang/Object;)Ljava/lang/Object;

    move-result-object v8

    move-object v9, v8

    check-cast v9, Ljava/lang/String;

    if-nez v9, :cond_8f

    goto :goto_32

    :cond_8f
    new-instance v8, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;

    invoke-direct {v8, v3, v2, v9}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;-><init>(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V

    invoke-interface {v0, v2, v8}, Ljava/util/Map;->putIfAbsent(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    goto :goto_32

    :cond_98
    new-instance p0, Ljava/util/ArrayList;

    invoke-interface {v0}, Ljava/util/Map;->values()Ljava/util/Collection;

    move-result-object p1

    invoke-direct {p0, p1}, Ljava/util/ArrayList;-><init>(Ljava/util/Collection;)V

    new-instance p1, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$$ExternalSyntheticLambda2;

    invoke-direct {p1}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$$ExternalSyntheticLambda2;-><init>()V

    invoke-static {p1}, Ljava/util/Comparator;->comparing(Ljava/util/function/Function;)Ljava/util/Comparator;

    move-result-object p1

    new-instance v0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$$ExternalSyntheticLambda3;

    invoke-direct {v0}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$$ExternalSyntheticLambda3;-><init>()V

    invoke-interface {p1, v0}, Ljava/util/Comparator;->thenComparing(Ljava/util/function/Function;)Ljava/util/Comparator;

    move-result-object p1

    invoke-interface {p0, p1}, Ljava/util/List;->sort(Ljava/util/Comparator;)V

    return-object p0
.end method

.method private static request(Ljava/lang/String;ZLjava/lang/String;)Ljava/lang/String;
    .locals 10
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Ljava/lang/Exception;
        }
    .end annotation

    new-instance v0, Ljava/net/URL;

    invoke-direct {v0, p0}, Ljava/net/URL;-><init>(Ljava/lang/String;)V

    invoke-static {}, Ljava/lang/System;->nanoTime()J

    move-result-wide v1

    sget-object p0, Ljava/util/concurrent/TimeUnit;->SECONDS:Ljava/util/concurrent/TimeUnit;

    const-wide/16 v3, 0x19

    invoke-virtual {p0, v3, v4}, Ljava/util/concurrent/TimeUnit;->toNanos(J)J

    move-result-wide v3

    add-long/2addr v1, v3

    const/4 p0, 0x0

    move v3, p0

    :goto_14
    const/4 v4, 0x4

    if-ge v3, v4, :cond_154

    invoke-static {v0, p1}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->checkUrl(Ljava/net/URL;Z)V

    invoke-virtual {v0}, Ljava/net/URL;->openConnection()Ljava/net/URLConnection;

    move-result-object v4

    check-cast v4, Ljava/net/HttpURLConnection;

    invoke-virtual {v4, p0}, Ljava/net/HttpURLConnection;->setInstanceFollowRedirects(Z)V

    const/16 v5, 0x1f40

    invoke-virtual {v4, v5}, Ljava/net/HttpURLConnection;->setConnectTimeout(I)V

    const/16 v5, 0x2710

    invoke-virtual {v4, v5}, Ljava/net/HttpURLConnection;->setReadTimeout(I)V

    const-string v5, "User-Agent"

    const-string v6, "UN1CA-PixelMetadata/1.0"

    invoke-virtual {v4, v5, v6}, Ljava/net/HttpURLConnection;->setRequestProperty(Ljava/lang/String;Ljava/lang/String;)V

    if-eqz p1, :cond_3d

    const-string v5, "Range"

    const-string v6, "bytes=0-16383"

    invoke-virtual {v4, v5, v6}, Ljava/net/HttpURLConnection;->setRequestProperty(Ljava/lang/String;Ljava/lang/String;)V

    :cond_3d
    if-eqz p2, :cond_57

    const-string v5, "content-flashstation-pa.googleapis.com"

    invoke-virtual {v0}, Ljava/net/URL;->getHost()Ljava/lang/String;

    move-result-object v6

    invoke-virtual {v5, v6}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v5

    if-eqz v5, :cond_57

    const-string v5, "Referer"

    const-string v6, "https://flash.android.com"

    invoke-virtual {v4, v5, v6}, Ljava/net/HttpURLConnection;->setRequestProperty(Ljava/lang/String;Ljava/lang/String;)V

    const-string v5, "X-Goog-Api-Key"

    invoke-virtual {v4, v5, p2}, Ljava/net/HttpURLConnection;->setRequestProperty(Ljava/lang/String;Ljava/lang/String;)V

    :cond_57
    :try_start_57
    invoke-virtual {v4}, Ljava/net/HttpURLConnection;->getResponseCode()I

    move-result v5

    const/16 v6, 0x12c

    if-lt v5, v6, :cond_84

    const/16 v6, 0x134

    if-gt v5, v6, :cond_84

    const/16 v6, 0x130

    if-eq v5, v6, :cond_84

    const-string v5, "Location"

    invoke-virtual {v4, v5}, Ljava/net/HttpURLConnection;->getHeaderField(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v5

    if-eqz v5, :cond_7c

    new-instance v6, Ljava/net/URL;

    invoke-direct {v6, v0, v5}, Ljava/net/URL;-><init>(Ljava/net/URL;Ljava/lang/String;)V
    :try_end_74
    .catchall {:try_start_57 .. :try_end_74} :catchall_14f

    invoke-virtual {v4}, Ljava/net/HttpURLConnection;->disconnect()V

    nop

    add-int/lit8 v3, v3, 0x1

    move-object v0, v6

    goto :goto_14

    :cond_7c
    :try_start_7c
    new-instance p0, Ljava/io/IOException;

    const-string p1, "Invalid redirect"

    invoke-direct {p0, p1}, Ljava/io/IOException;-><init>(Ljava/lang/String;)V

    throw p0

    :cond_84
    const/16 p2, 0xc8

    const/16 v0, 0xce

    if-eq v5, p2, :cond_a8

    if-eqz p1, :cond_8f

    if-ne v5, v0, :cond_8f

    goto :goto_a8

    :cond_8f
    new-instance p0, Ljava/io/IOException;

    new-instance p1, Ljava/lang/StringBuilder;

    invoke-direct {p1}, Ljava/lang/StringBuilder;-><init>()V

    const-string p2, "HTTP error "

    invoke-virtual {p1, p2}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object p1

    invoke-virtual {p1, v5}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;

    move-result-object p1

    invoke-virtual {p1}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object p1

    invoke-direct {p0, p1}, Ljava/io/IOException;-><init>(Ljava/lang/String;)V

    throw p0

    :cond_a8
    :goto_a8
    if-ne v5, v0, :cond_c5

    const-string p2, "Content-Range"

    invoke-virtual {v4, p2}, Ljava/net/HttpURLConnection;->getHeaderField(Ljava/lang/String;)Ljava/lang/String;

    move-result-object p2

    invoke-static {p2}, Ljava/lang/String;->valueOf(Ljava/lang/Object;)Ljava/lang/String;

    move-result-object p2

    const-string v0, "bytes 0-"

    invoke-virtual {p2, v0}, Ljava/lang/String;->startsWith(Ljava/lang/String;)Z

    move-result p2

    if-eqz p2, :cond_bd

    goto :goto_c5

    :cond_bd
    new-instance p0, Ljava/io/IOException;

    const-string p1, "Invalid OTA Content-Range"

    invoke-direct {p0, p1}, Ljava/io/IOException;-><init>(Ljava/lang/String;)V

    throw p0

    :cond_c5
    :goto_c5
    if-eqz p1, :cond_ca

    const/16 p2, 0x4000

    goto :goto_cc

    :cond_ca
    const/high16 p2, 0x400000

    :goto_cc
    invoke-virtual {v4}, Ljava/net/HttpURLConnection;->getInputStream()Ljava/io/InputStream;

    move-result-object v0
    :try_end_d0
    .catchall {:try_start_7c .. :try_end_d0} :catchall_14f

    :try_start_d0
    new-instance v3, Ljava/io/ByteArrayOutputStream;

    invoke-direct {v3}, Ljava/io/ByteArrayOutputStream;-><init>()V
    :try_end_d5
    .catchall {:try_start_d0 .. :try_end_d5} :catchall_143

    const/16 v5, 0x1000

    :try_start_d7
    new-array v6, v5, [B

    :goto_d9
    invoke-static {}, Ljava/lang/Thread;->currentThread()Ljava/lang/Thread;

    move-result-object v7

    invoke-virtual {v7}, Ljava/lang/Thread;->isInterrupted()Z

    move-result v7

    if-nez v7, :cond_131

    invoke-static {}, Ljava/lang/System;->nanoTime()J

    move-result-wide v7

    cmp-long v7, v7, v1

    if-gtz v7, :cond_131

    invoke-virtual {v3}, Ljava/io/ByteArrayOutputStream;->size()I

    move-result v7

    sub-int v7, p2, v7

    if-eqz p1, :cond_f6

    if-nez v7, :cond_f6

    goto :goto_107

    :cond_f6
    if-eqz p1, :cond_fa

    move v8, p0

    goto :goto_fb

    :cond_fa
    const/4 v8, 0x1

    :goto_fb
    add-int/2addr v8, v7

    invoke-static {v5, v8}, Ljava/lang/Math;->min(II)I

    move-result v8

    invoke-virtual {v0, v6, p0, v8}, Ljava/io/InputStream;->read([BII)I

    move-result v8

    const/4 v9, -0x1

    if-ne v8, v9, :cond_123

    :goto_107
    new-instance p0, Ljava/lang/String;

    invoke-virtual {v3}, Ljava/io/ByteArrayOutputStream;->toByteArray()[B

    move-result-object p2

    if-eqz p1, :cond_112

    sget-object p1, Ljava/nio/charset/StandardCharsets;->ISO_8859_1:Ljava/nio/charset/Charset;

    goto :goto_114

    :cond_112
    sget-object p1, Ljava/nio/charset/StandardCharsets;->UTF_8:Ljava/nio/charset/Charset;

    :goto_114
    invoke-direct {p0, p2, p1}, Ljava/lang/String;-><init>([BLjava/nio/charset/Charset;)V
    :try_end_117
    .catchall {:try_start_d7 .. :try_end_117} :catchall_139

    :try_start_117
    invoke-virtual {v3}, Ljava/io/ByteArrayOutputStream;->close()V
    :try_end_11a
    .catchall {:try_start_117 .. :try_end_11a} :catchall_143

    if-eqz v0, :cond_11f

    :try_start_11c
    invoke-virtual {v0}, Ljava/io/InputStream;->close()V
    :try_end_11f
    .catchall {:try_start_11c .. :try_end_11f} :catchall_14f

    :cond_11f
    invoke-virtual {v4}, Ljava/net/HttpURLConnection;->disconnect()V

    return-object p0

    :cond_123
    if-gt v8, v7, :cond_129

    :try_start_125
    invoke-virtual {v3, v6, p0, v8}, Ljava/io/ByteArrayOutputStream;->write([BII)V

    goto :goto_d9

    :cond_129
    new-instance p0, Ljava/io/IOException;

    const-string p1, "Response size limit exceeded"

    invoke-direct {p0, p1}, Ljava/io/IOException;-><init>(Ljava/lang/String;)V

    throw p0

    :cond_131
    new-instance p0, Ljava/io/IOException;

    const-string p1, "Download timed out"

    invoke-direct {p0, p1}, Ljava/io/IOException;-><init>(Ljava/lang/String;)V

    throw p0
    :try_end_139
    .catchall {:try_start_125 .. :try_end_139} :catchall_139

    :catchall_139
    move-exception p0

    :try_start_13a
    invoke-virtual {v3}, Ljava/io/ByteArrayOutputStream;->close()V
    :try_end_13d
    .catchall {:try_start_13a .. :try_end_13d} :catchall_13e

    goto :goto_142

    :catchall_13e
    move-exception p1

    :try_start_13f
    invoke-virtual {p0, p1}, Ljava/lang/Throwable;->addSuppressed(Ljava/lang/Throwable;)V

    :goto_142
    throw p0
    :try_end_143
    .catchall {:try_start_13f .. :try_end_143} :catchall_143

    :catchall_143
    move-exception p0

    if-eqz v0, :cond_14e

    :try_start_146
    invoke-virtual {v0}, Ljava/io/InputStream;->close()V
    :try_end_149
    .catchall {:try_start_146 .. :try_end_149} :catchall_14a

    goto :goto_14e

    :catchall_14a
    move-exception p1

    :try_start_14b
    invoke-virtual {p0, p1}, Ljava/lang/Throwable;->addSuppressed(Ljava/lang/Throwable;)V

    :cond_14e
    :goto_14e
    throw p0
    :try_end_14f
    .catchall {:try_start_14b .. :try_end_14f} :catchall_14f

    :catchall_14f
    move-exception p0

    invoke-virtual {v4}, Ljava/net/HttpURLConnection;->disconnect()V

    throw p0

    :cond_154
    new-instance p0, Ljava/io/IOException;

    const-string p1, "Too many redirects"

    invoke-direct {p0, p1}, Ljava/io/IOException;-><init>(Ljava/lang/String;)V

    throw p0
.end method


# virtual methods
.method public discover(Z)Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;
    .locals 13
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Ljava/lang/Exception;
        }
    .end annotation

    iget-object v0, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->source:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Source;

    const-string v1, "https://developer.android.com/about/versions"

    const/4 v2, 0x0

    const/4 v3, 0x0

    invoke-interface {v0, v1, v2, v3}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Source;->get(Ljava/lang/String;ZLjava/lang/String;)Ljava/lang/String;

    move-result-object v0

    new-instance v1, Ljava/util/TreeSet;

    invoke-static {}, Ljava/util/Collections;->reverseOrder()Ljava/util/Comparator;

    move-result-object v4

    invoke-direct {v1, v4}, Ljava/util/TreeSet;-><init>(Ljava/util/Comparator;)V

    const-string v4, "(?:https://developer\\.android\\.com)?/about/versions/(\\d+)(?:[\"/])"

    invoke-static {v4, v0}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->match(Ljava/lang/String;Ljava/lang/String;)Ljava/util/regex/Matcher;

    move-result-object v0

    :goto_19
    invoke-virtual {v0}, Ljava/util/regex/Matcher;->find()Z

    move-result v4

    const/4 v5, 0x1

    if-eqz v4, :cond_30

    invoke-virtual {v0, v5}, Ljava/util/regex/Matcher;->group(I)Ljava/lang/String;

    move-result-object v4

    invoke-static {v4}, Ljava/lang/Integer;->parseInt(Ljava/lang/String;)I

    move-result v4

    invoke-static {v4}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v4

    invoke-virtual {v1, v4}, Ljava/util/TreeSet;->add(Ljava/lang/Object;)Z

    goto :goto_19

    :cond_30
    invoke-virtual {v1}, Ljava/util/TreeSet;->isEmpty()Z

    move-result v0

    if-nez v0, :cond_17d

    invoke-virtual {v1}, Ljava/util/TreeSet;->first()Ljava/lang/Object;

    move-result-object v0

    check-cast v0, Ljava/lang/Integer;

    invoke-virtual {v0}, Ljava/lang/Integer;->intValue()I

    move-result v0

    add-int/2addr v0, v5

    invoke-static {v0}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v0

    invoke-virtual {v1, v0}, Ljava/util/TreeSet;->add(Ljava/lang/Object;)Z

    new-instance v0, Ljava/util/LinkedHashMap;

    invoke-direct {v0}, Ljava/util/LinkedHashMap;-><init>()V

    nop

    nop

    invoke-virtual {v1}, Ljava/util/TreeSet;->iterator()Ljava/util/Iterator;

    move-result-object v1

    move v4, v2

    move v6, v4

    :goto_55
    invoke-interface {v1}, Ljava/util/Iterator;->hasNext()Z

    move-result v7

    if-eqz v7, :cond_13d

    invoke-interface {v1}, Ljava/util/Iterator;->next()Ljava/lang/Object;

    move-result-object v7

    check-cast v7, Ljava/lang/Integer;

    invoke-virtual {v7}, Ljava/lang/Integer;->intValue()I

    move-result v7

    add-int/2addr v4, v5

    const/4 v8, 0x4

    if-le v4, v8, :cond_6b

    goto/16 :goto_13d

    :cond_6b
    invoke-static {}, Ljava/lang/Thread;->currentThread()Ljava/lang/Thread;

    move-result-object v8

    invoke-virtual {v8}, Ljava/lang/Thread;->isInterrupted()Z

    move-result v8

    if-nez v8, :cond_135

    const-string v8, "https://developer.android.com/about/versions/"

    if-eqz p1, :cond_98

    :try_start_79
    iget-object v9, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->source:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Source;

    new-instance v10, Ljava/lang/StringBuilder;

    invoke-direct {v10}, Ljava/lang/StringBuilder;-><init>()V

    invoke-virtual {v10, v8}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v8

    invoke-virtual {v8, v7}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;

    move-result-object v8

    invoke-virtual {v8}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v8

    invoke-interface {v9, v8, v2, v3}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Source;->get(Ljava/lang/String;ZLjava/lang/String;)Ljava/lang/String;

    move-result-object v8

    invoke-static {v8, v7}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->canaryPages(Ljava/lang/String;I)Ljava/util/List;

    move-result-object v7
    :try_end_94
    .catch Ljava/io/IOException; {:try_start_79 .. :try_end_94} :catch_95

    goto :goto_d8

    :catch_95
    move-exception v7

    goto/16 :goto_133

    :cond_98
    nop

    :try_start_99
    iget-object v9, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->source:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Source;

    new-instance v10, Ljava/lang/StringBuilder;

    invoke-direct {v10}, Ljava/lang/StringBuilder;-><init>()V

    invoke-virtual {v10, v8}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v8

    invoke-virtual {v8, v7}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;

    move-result-object v8

    invoke-virtual {v8}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v8

    invoke-interface {v9, v8, v2, v3}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Source;->get(Ljava/lang/String;ZLjava/lang/String;)Ljava/lang/String;

    move-result-object v8
    :try_end_b0
    .catch Ljava/io/IOException; {:try_start_99 .. :try_end_b0} :catch_b1

    goto :goto_b3

    :catch_b1
    move-exception v8

    move-object v8, v3

    :goto_b3
    if-eqz v8, :cond_ba

    :try_start_b5
    invoke-static {v8, v7}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->betaOtaPages(Ljava/lang/String;I)Ljava/util/List;

    move-result-object v7

    goto :goto_d7

    :cond_ba
    new-instance v8, Ljava/lang/StringBuilder;

    invoke-direct {v8}, Ljava/lang/StringBuilder;-><init>()V

    const-string v9, "/about/versions/"

    invoke-virtual {v8, v9}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v8

    invoke-virtual {v8, v7}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;

    move-result-object v7

    const-string v8, "/download-ota"

    invoke-virtual {v7, v8}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v7

    invoke-virtual {v7}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v7

    invoke-static {v7}, Ljava/util/Collections;->singletonList(Ljava/lang/Object;)Ljava/util/List;

    move-result-object v7

    :goto_d7
    nop

    :goto_d8
    nop

    invoke-interface {v7}, Ljava/util/List;->iterator()Ljava/util/Iterator;

    move-result-object v7

    move v8, v2

    :goto_de
    invoke-interface {v7}, Ljava/util/Iterator;->hasNext()Z

    move-result v9

    if-eqz v9, :cond_122

    invoke-interface {v7}, Ljava/util/Iterator;->next()Ljava/lang/Object;

    move-result-object v9

    check-cast v9, Ljava/lang/String;
    :try_end_ea
    .catch Ljava/io/IOException; {:try_start_b5 .. :try_end_ea} :catch_95

    :try_start_ea
    iget-object v10, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->source:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Source;

    new-instance v11, Ljava/lang/StringBuilder;

    invoke-direct {v11}, Ljava/lang/StringBuilder;-><init>()V

    const-string v12, "https://developer.android.com"

    invoke-virtual {v11, v12}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v11

    invoke-virtual {v11, v9}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v9

    invoke-virtual {v9}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v9

    invoke-interface {v10, v9, v2, v3}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Source;->get(Ljava/lang/String;ZLjava/lang/String;)Ljava/lang/String;

    move-result-object v9

    invoke-static {v9, p1}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->parseDevices(Ljava/lang/String;Z)Ljava/util/List;

    move-result-object v9

    invoke-interface {v9}, Ljava/util/List;->iterator()Ljava/util/Iterator;

    move-result-object v9

    :goto_10b
    invoke-interface {v9}, Ljava/util/Iterator;->hasNext()Z

    move-result v10

    if-eqz v10, :cond_11f

    invoke-interface {v9}, Ljava/util/Iterator;->next()Ljava/lang/Object;

    move-result-object v10

    check-cast v10, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;

    iget-object v11, v10, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;->code:Ljava/lang/String;

    invoke-interface {v0, v11, v10}, Ljava/util/Map;->putIfAbsent(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;
    :try_end_11c
    .catch Ljava/io/IOException; {:try_start_ea .. :try_end_11c} :catch_120

    nop

    move v8, v5

    goto :goto_10b

    :cond_11f
    goto :goto_121

    :catch_120
    move-exception v9

    :goto_121
    goto :goto_de

    :cond_122
    if-eqz v8, :cond_132

    add-int/lit8 v6, v6, 0x1

    :try_start_126
    const-string v7, "bluejay"

    invoke-interface {v0, v7}, Ljava/util/Map;->containsKey(Ljava/lang/Object;)Z

    move-result v7
    :try_end_12c
    .catch Ljava/io/IOException; {:try_start_126 .. :try_end_12c} :catch_95

    if-nez v7, :cond_13d

    const/4 v7, 0x2

    if-lt v6, v7, :cond_132

    goto :goto_13d

    :cond_132
    nop

    :goto_133
    goto/16 :goto_55

    :cond_135
    new-instance p1, Ljava/io/IOException;

    const-string v0, "Cancelled"

    invoke-direct {p1, v0}, Ljava/io/IOException;-><init>(Ljava/lang/String;)V

    throw p1

    :cond_13d
    :goto_13d
    invoke-interface {v0}, Ljava/util/Map;->isEmpty()Z

    move-result v1

    if-nez v1, :cond_175

    new-instance v1, Ljava/util/ArrayList;

    invoke-interface {v0}, Ljava/util/Map;->values()Ljava/util/Collection;

    move-result-object v0

    invoke-direct {v1, v0}, Ljava/util/ArrayList;-><init>(Ljava/util/Collection;)V

    new-instance v0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$$ExternalSyntheticLambda0;

    invoke-direct {v0}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$$ExternalSyntheticLambda0;-><init>()V

    invoke-static {v0}, Ljava/util/Comparator;->comparing(Ljava/util/function/Function;)Ljava/util/Comparator;

    move-result-object v0

    new-instance v4, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$$ExternalSyntheticLambda1;

    invoke-direct {v4}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$$ExternalSyntheticLambda1;-><init>()V

    invoke-interface {v0, v4}, Ljava/util/Comparator;->thenComparing(Ljava/util/function/Function;)Ljava/util/Comparator;

    move-result-object v0

    invoke-interface {v1, v0}, Ljava/util/List;->sort(Ljava/util/Comparator;)V

    if-eqz p1, :cond_16f

    iget-object v0, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->source:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Source;

    const-string v4, "https://flash.android.com"

    invoke-interface {v0, v4, v2, v3}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Source;->get(Ljava/lang/String;ZLjava/lang/String;)Ljava/lang/String;

    move-result-object v0

    invoke-static {v0}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->flashApiKey(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v3

    :cond_16f
    new-instance v0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;

    invoke-direct {v0, p1, v1, v3}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;-><init>(ZLjava/util/List;Ljava/lang/String;)V

    return-object v0

    :cond_175
    new-instance p1, Ljava/io/IOException;

    const-string v0, "No Pixel devices found for selected channel"

    invoke-direct {p1, v0}, Ljava/io/IOException;-><init>(Ljava/lang/String;)V

    throw p1

    :cond_17d
    new-instance p1, Ljava/io/IOException;

    const-string v0, "Could not fetch Android version list"

    invoke-direct {p1, v0}, Ljava/io/IOException;-><init>(Ljava/lang/String;)V

    throw p1
.end method

.method public download(Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;Ljava/lang/String;)Lorg/json/JSONObject;
    .locals 4
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Ljava/lang/Exception;
        }
    .end annotation

    if-eqz p1, :cond_58

    if-eqz p2, :cond_58

    iget-object v0, p1, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->devices:Ljava/util/List;

    invoke-interface {v0, p2}, Ljava/util/List;->contains(Ljava/lang/Object;)Z

    move-result v0

    if-eqz v0, :cond_58

    iget-boolean v0, p1, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->canary:Z

    if-eqz v0, :cond_3f

    iget-object v0, p2, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;->code:Ljava/lang/String;

    iget-object v1, p1, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->key:Ljava/lang/String;

    new-instance v2, Ljava/lang/StringBuilder;

    invoke-direct {v2}, Ljava/lang/StringBuilder;-><init>()V

    const-string v3, "https://content-flashstation-pa.googleapis.com/v1/builds?product="

    invoke-virtual {v2, v3}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v2

    invoke-virtual {v2, v0}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v0

    const-string v2, "_beta&key="

    invoke-virtual {v0, v2}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v0

    invoke-virtual {v0, v1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v0

    invoke-virtual {v0}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v0

    iget-object v1, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->source:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Source;

    const/4 v2, 0x0

    iget-object p1, p1, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->key:Ljava/lang/String;

    invoke-interface {v1, v0, v2, p1}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Source;->get(Ljava/lang/String;ZLjava/lang/String;)Ljava/lang/String;

    move-result-object p1

    invoke-static {p2, p1}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->fromCanary(Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;Ljava/lang/String;)Ljava/lang/String;

    move-result-object p1

    goto :goto_4d

    :cond_3f
    iget-object p1, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->source:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Source;

    iget-object v0, p2, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;->ota:Ljava/lang/String;

    const/4 v1, 0x1

    const/4 v2, 0x0

    invoke-interface {p1, v0, v1, v2}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Source;->get(Ljava/lang/String;ZLjava/lang/String;)Ljava/lang/String;

    move-result-object p1

    invoke-static {p2, p1}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->fromOta(Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;Ljava/lang/String;)Ljava/lang/String;

    move-result-object p1

    :goto_4d
    sget-object p2, Ljava/nio/charset/StandardCharsets;->UTF_8:Ljava/nio/charset/Charset;

    invoke-virtual {p1, p2}, Ljava/lang/String;->getBytes(Ljava/nio/charset/Charset;)[B

    move-result-object p1

    invoke-static {p1, p3}, Lio/mesalabs/unica/settings/pif/PifImport;->normalizeJson([BLjava/lang/String;)Lorg/json/JSONObject;

    move-result-object p1

    return-object p1

    :cond_58
    new-instance p1, Ljava/lang/IllegalArgumentException;

    const-string p2, "Invalid device selection"

    invoke-direct {p1, p2}, Ljava/lang/IllegalArgumentException;-><init>(Ljava/lang/String;)V

    throw p1
.end method
