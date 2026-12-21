.class public final Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;
.super Ljava/lang/Object;
.source "PixelBetaFetcher.java"


# annotations
.annotation system Ldalvik/annotation/EnclosingClass;
    value = Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;
.end annotation

.annotation system Ldalvik/annotation/InnerClass;
    accessFlags = 0x19
    name = "Device"
.end annotation


# instance fields
.field public final code:Ljava/lang/String;

.field public final name:Ljava/lang/String;

.field public final ota:Ljava/lang/String;


# direct methods
.method public constructor <init>(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V
    .locals 0

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    iput-object p1, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;->name:Ljava/lang/String;

    iput-object p2, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;->code:Ljava/lang/String;

    iput-object p3, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;->ota:Ljava/lang/String;

    return-void
.end method
