.class public final synthetic Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda8;
.super Ljava/lang/Object;
.source "D8$$SyntheticClass"

# interfaces
.implements Landroid/content/DialogInterface$OnClickListener;


# instance fields
.field public final synthetic f$0:Landroid/content/Context;

.field public final synthetic f$1:Landroidx/preference/Preference;


# direct methods
.method public synthetic constructor <init>(Landroid/content/Context;Landroidx/preference/Preference;)V
    .locals 0

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    iput-object p1, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda8;->f$0:Landroid/content/Context;

    iput-object p2, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda8;->f$1:Landroidx/preference/Preference;

    return-void
.end method


# virtual methods
.method public final onClick(Landroid/content/DialogInterface;I)V
    .locals 2

    iget-object v0, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda8;->f$0:Landroid/content/Context;

    iget-object v1, p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda8;->f$1:Landroidx/preference/Preference;

    invoke-static {v0, v1, p1, p2}, Lio/mesalabs/unica/settings/pif/PIFUtils;->lambda$updatePIF$1(Landroid/content/Context;Landroidx/preference/Preference;Landroid/content/DialogInterface;I)V

    return-void
.end method
