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
.field public final canary:Z

.field public final devices:Ljava/util/List;
    .annotation system Ldalvik/annotation/Signature;
        value = {
            "Ljava/util/List<",
            "Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;",
            ">;"
        }
    .end annotation
.end field

.field public final key:Ljava/lang/String;


# direct methods
.method public constructor <init>(ZLjava/util/List;Ljava/lang/String;)V
    .locals 0
    .annotation system Ldalvik/annotation/Signature;
        value = {
            "(Z",
            "Ljava/util/List<",
            "Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;",
            ">;",
            "Ljava/lang/String;",
            ")V"
        }
    .end annotation

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    iput-boolean p1, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->canary:Z

    iput-object p2, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->devices:Ljava/util/List;

    iput-object p3, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->key:Ljava/lang/String;

    return-void
.end method
