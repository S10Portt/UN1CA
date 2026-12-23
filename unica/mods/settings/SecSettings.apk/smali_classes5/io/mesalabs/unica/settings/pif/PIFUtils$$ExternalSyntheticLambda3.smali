.class public final synthetic Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda3;
.super Ljava/lang/Object;
.source "D8$$SyntheticClass"

# interfaces
.implements Ljava/lang/Runnable;


# instance fields
.field public final synthetic f$0:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;

.field public final synthetic f$1:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;

.field public final synthetic f$2:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;

.field public final synthetic f$3:Landroid/os/Handler;

.field public final synthetic f$4:Landroid/content/Context;

.field public final synthetic f$5:Landroidx/preference/Preference;


# direct methods
.method public synthetic constructor <init>(Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;Landroid/os/Handler;Landroid/content/Context;Landroidx/preference/Preference;)V
    .locals 0

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    iput-object p1, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda3;->f$0:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;

    iput-object p2, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda3;->f$1:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;

    iput-object p3, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda3;->f$2:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;

    iput-object p4, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda3;->f$3:Landroid/os/Handler;

    iput-object p5, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda3;->f$4:Landroid/content/Context;

    iput-object p6, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda3;->f$5:Landroidx/preference/Preference;

    return-void
.end method


# virtual methods
.method public final run()V
    .locals 6

    iget-object v0, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda3;->f$0:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;

    iget-object v1, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda3;->f$1:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;

    iget-object v2, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda3;->f$2:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;

    iget-object v3, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda3;->f$3:Landroid/os/Handler;

    iget-object v4, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda3;->f$4:Landroid/content/Context;

    iget-object v5, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda3;->f$5:Landroidx/preference/Preference;

    invoke-static/range {v0 .. v5}, Lio/mesalabs/unica/settings/pif/PIFUtils;->lambda$downloadAndApply$8(Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;Landroid/os/Handler;Landroid/content/Context;Landroidx/preference/Preference;)V

    return-void
.end method
