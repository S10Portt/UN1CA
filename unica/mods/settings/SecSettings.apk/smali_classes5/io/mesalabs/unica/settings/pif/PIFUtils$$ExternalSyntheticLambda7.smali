.class public final synthetic Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda7;
.super Ljava/lang/Object;
.source "D8$$SyntheticClass"

# interfaces
.implements Ljava/lang/Runnable;


# instance fields
.field public final synthetic f$0:Landroid/content/Context;

.field public final synthetic f$1:Landroidx/preference/Preference;

.field public final synthetic f$2:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;

.field public final synthetic f$3:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;


# direct methods
.method public synthetic constructor <init>(Landroid/content/Context;Landroidx/preference/Preference;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;)V
    .locals 0

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    iput-object p1, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda7;->f$0:Landroid/content/Context;

    iput-object p2, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda7;->f$1:Landroidx/preference/Preference;

    iput-object p3, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda7;->f$2:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;

    iput-object p4, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda7;->f$3:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;

    return-void
.end method


# virtual methods
.method public final run()V
    .locals 4

    iget-object v0, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda7;->f$0:Landroid/content/Context;

    iget-object v1, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda7;->f$1:Landroidx/preference/Preference;

    iget-object v2, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda7;->f$2:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;

    iget-object v3, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda7;->f$3:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;

    invoke-static {v0, v1, v2, v3}, Lio/mesalabs/unica/settings/pif/PIFUtils;->lambda$discoverDevices$1(Landroid/content/Context;Landroidx/preference/Preference;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;)V

    return-void
.end method
