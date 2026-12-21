.class public final synthetic Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$$ExternalSyntheticLambda2;
.super Ljava/lang/Object;
.source "D8$$SyntheticClass"

# interfaces
.implements Ljava/util/function/Function;


# direct methods
.method public synthetic constructor <init>()V
    .locals 0

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    return-void
.end method


# virtual methods
.method public final apply(Ljava/lang/Object;)Ljava/lang/Object;
    .locals 0

    check-cast p1, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;

    invoke-static {p1}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->lambda$parseDevices$3(Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Device;)Ljava/lang/Boolean;

    move-result-object p1

    return-object p1
.end method
