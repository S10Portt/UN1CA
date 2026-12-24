.class public final Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;
.super Ljava/lang/Object;
.source "PixelBetaFetcher.java"


# annotations
.annotation system Ldalvik/annotation/EnclosingClass;
    value = Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;
.end annotation

.annotation system Ldalvik/annotation/InnerClass;
    accessFlags = 0x19
    name = "Catalog"
.end annotation


# instance fields
.field public final defaultCodename:Ljava/lang/String;

.field public final defaultInitialSdk:Ljava/lang/String;

.field public final generationOrder:Ljava/util/List;
    .annotation system Ldalvik/annotation/Signature;
        value = {
            "Ljava/util/List<",
            "Ljava/lang/String;",
            ">;"
        }
    .end annotation
.end field

.field public final initialSdk:Ljava/util/Map;
    .annotation system Ldalvik/annotation/Signature;
        value = {
            "Ljava/util/Map<",
            "Ljava/lang/String;",
            "Ljava/lang/String;",
            ">;"
        }
    .end annotation
.end field

.field public final models:Ljava/util/Map;
    .annotation system Ldalvik/annotation/Signature;
        value = {
            "Ljava/util/Map<",
            "Ljava/lang/String;",
            "Ljava/lang/String;",
            ">;"
        }
    .end annotation
.end field

.field public final pickerOrder:Ljava/util/List;
    .annotation system Ldalvik/annotation/Signature;
        value = {
            "Ljava/util/List<",
            "Ljava/lang/String;",
            ">;"
        }
    .end annotation
.end field

.field public final profiles:Ljava/util/List;
    .annotation system Ldalvik/annotation/Signature;
        value = {
            "Ljava/util/List<",
            "Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;",
            ">;"
        }
    .end annotation
.end field


# direct methods
.method constructor <init>(Ljava/util/List;Ljava/lang/String;Ljava/lang/String;Ljava/util/List;Ljava/util/List;Ljava/util/Map;Ljava/util/Map;)V
    .locals 0
    .annotation system Ldalvik/annotation/Signature;
        value = {
            "(",
            "Ljava/util/List<",
            "Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;",
            ">;",
            "Ljava/lang/String;",
            "Ljava/lang/String;",
            "Ljava/util/List<",
            "Ljava/lang/String;",
            ">;",
            "Ljava/util/List<",
            "Ljava/lang/String;",
            ">;",
            "Ljava/util/Map<",
            "Ljava/lang/String;",
            "Ljava/lang/String;",
            ">;",
            "Ljava/util/Map<",
            "Ljava/lang/String;",
            "Ljava/lang/String;",
            ">;)V"
        }
    .end annotation

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    invoke-static {p1}, Ljava/util/Collections;->unmodifiableList(Ljava/util/List;)Ljava/util/List;

    move-result-object p1

    iput-object p1, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->profiles:Ljava/util/List;

    iput-object p2, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->defaultCodename:Ljava/lang/String;

    iput-object p3, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->defaultInitialSdk:Ljava/lang/String;

    invoke-static {p4}, Ljava/util/Collections;->unmodifiableList(Ljava/util/List;)Ljava/util/List;

    move-result-object p1

    iput-object p1, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->generationOrder:Ljava/util/List;

    invoke-static {p5}, Ljava/util/Collections;->unmodifiableList(Ljava/util/List;)Ljava/util/List;

    move-result-object p1

    iput-object p1, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->pickerOrder:Ljava/util/List;

    invoke-static {p6}, Ljava/util/Collections;->unmodifiableMap(Ljava/util/Map;)Ljava/util/Map;

    move-result-object p1

    iput-object p1, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->models:Ljava/util/Map;

    invoke-static {p7}, Ljava/util/Collections;->unmodifiableMap(Ljava/util/Map;)Ljava/util/Map;

    move-result-object p1

    iput-object p1, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->initialSdk:Ljava/util/Map;

    return-void
.end method


# virtual methods
.method public withRecommended()Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;
    .locals 8

    new-instance v1, Ljava/util/ArrayList;

    iget-object v0, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->profiles:Ljava/util/List;

    invoke-interface {v0}, Ljava/util/List;->size()I

    move-result v0

    add-int/lit8 v0, v0, 0x1

    invoke-direct {v1, v0}, Ljava/util/ArrayList;-><init>(I)V

    invoke-static {}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->-$$Nest$sfgetRECOMMENDED_PROFILE()Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;

    move-result-object v0

    invoke-interface {v1, v0}, Ljava/util/List;->add(Ljava/lang/Object;)Z

    iget-object v0, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->profiles:Ljava/util/List;

    invoke-interface {v0}, Ljava/util/List;->iterator()Ljava/util/Iterator;

    move-result-object v0

    :goto_1a
    invoke-interface {v0}, Ljava/util/Iterator;->hasNext()Z

    move-result v2

    if-eqz v2, :cond_34

    invoke-interface {v0}, Ljava/util/Iterator;->next()Ljava/lang/Object;

    move-result-object v2

    check-cast v2, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;

    const-string v3, "bluejay"

    iget-object v4, v2, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->codename:Ljava/lang/String;

    invoke-virtual {v3, v4}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v3

    if-nez v3, :cond_33

    invoke-interface {v1, v2}, Ljava/util/List;->add(Ljava/lang/Object;)Z

    :cond_33
    goto :goto_1a

    :cond_34
    new-instance v0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;

    iget-object v3, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->defaultInitialSdk:Ljava/lang/String;

    iget-object v4, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->generationOrder:Ljava/util/List;

    iget-object v5, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->pickerOrder:Ljava/util/List;

    iget-object v6, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->models:Ljava/util/Map;

    iget-object v7, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->initialSdk:Ljava/util/Map;

    const-string v2, "bluejay"

    invoke-direct/range {v0 .. v7}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;-><init>(Ljava/util/List;Ljava/lang/String;Ljava/lang/String;Ljava/util/List;Ljava/util/List;Ljava/util/Map;Ljava/util/Map;)V

    return-object v0
.end method
