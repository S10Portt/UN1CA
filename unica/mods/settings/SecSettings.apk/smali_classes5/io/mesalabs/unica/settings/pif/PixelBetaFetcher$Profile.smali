.class public final Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;
.super Ljava/lang/Object;
.source "PixelBetaFetcher.java"


# annotations
.annotation system Ldalvik/annotation/EnclosingClass;
    value = Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;
.end annotation

.annotation system Ldalvik/annotation/InnerClass;
    accessFlags = 0x19
    name = "Profile"
.end annotation


# instance fields
.field public final brand:Ljava/lang/String;

.field public final buildId:Ljava/lang/String;

.field public final codename:Ljava/lang/String;

.field public final device:Ljava/lang/String;

.field public final fingerprint:Ljava/lang/String;

.field public final initialSdk:Ljava/lang/String;

.field public final isCanary:Z

.field public final model:Ljava/lang/String;

.field public final product:Ljava/lang/String;

.field public final releaseDate:Ljava/lang/String;

.field public final securityPatch:Ljava/lang/String;


# direct methods
.method constructor <init>(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;ZLjava/lang/String;)V
    .locals 0

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    iput-object p1, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->codename:Ljava/lang/String;

    iput-object p2, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->model:Ljava/lang/String;

    iput-object p3, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->brand:Ljava/lang/String;

    iput-object p4, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->device:Ljava/lang/String;

    iput-object p5, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->product:Ljava/lang/String;

    iput-object p6, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->fingerprint:Ljava/lang/String;

    iput-object p7, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->buildId:Ljava/lang/String;

    iput-object p8, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->securityPatch:Ljava/lang/String;

    iput-object p9, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->releaseDate:Ljava/lang/String;

    iput-boolean p10, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->isCanary:Z

    iput-object p11, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->initialSdk:Ljava/lang/String;

    return-void
.end method
