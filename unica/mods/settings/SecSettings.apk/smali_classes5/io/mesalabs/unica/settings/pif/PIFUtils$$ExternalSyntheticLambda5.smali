.class public final synthetic Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda5;
.super Ljava/lang/Object;
.source "D8$$SyntheticClass"

# interfaces
.implements Landroid/content/DialogInterface$OnClickListener;


# instance fields
.field public final synthetic f$0:Landroid/content/Context;

.field public final synthetic f$1:Landroidx/preference/Preference;

.field public final synthetic f$2:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;

.field public final synthetic f$3:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;

.field public final synthetic f$4:[I


# direct methods
.method public synthetic constructor <init>(Landroid/content/Context;Landroidx/preference/Preference;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;[I)V
    .locals 0

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    iput-object p1, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda5;->f$0:Landroid/content/Context;

    iput-object p2, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda5;->f$1:Landroidx/preference/Preference;

    iput-object p3, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda5;->f$2:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;

    iput-object p4, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda5;->f$3:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;

    iput-object p5, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda5;->f$4:[I

    return-void
.end method


# virtual methods
.method public final onClick(Landroid/content/DialogInterface;I)V
    .locals 7

    iget-object v0, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda5;->f$0:Landroid/content/Context;

    iget-object v1, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda5;->f$1:Landroidx/preference/Preference;

    iget-object v2, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda5;->f$2:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;

    iget-object v3, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda5;->f$3:Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;

    iget-object v4, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda5;->f$4:[I

    move-object v5, p1

    move v6, p2

    invoke-static/range {v0 .. v6}, Lio/mesalabs/unica/settings/pif/PIFUtils;->lambda$showDevicePicker$5(Landroid/content/Context;Landroidx/preference/Preference;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;[ILandroid/content/DialogInterface;I)V

    return-void
.end method
