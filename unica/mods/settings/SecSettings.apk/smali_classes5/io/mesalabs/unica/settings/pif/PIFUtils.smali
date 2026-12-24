.class public final Lio/mesalabs/unica/settings/pif/PIFUtils;
.super Ljava/lang/Object;
.source "PIFUtils.java"


# static fields
.field private static final FILE_LIMIT:I = 0x20000

.field private static final GMS_FAMILY:[Ljava/lang/String;

.field private static final PLAY_STORE_PACKAGE:Ljava/lang/String; = "com.android.vending"

.field private static final STATUS_CHECKING:I = 0x0

.field private static final STATUS_CUSTOM:I = 0x3

.field private static final STATUS_DOWNLOADING:I = 0x7

.field private static final STATUS_ERROR:I = 0x4

.field private static final STATUS_ERROR_CUSTOM:I = 0x5

.field private static final STATUS_FETCHING_DEVICES:I = 0x6

.field private static final STATUS_UPDATED:I = 0x1

.field private static final STATUS_UP_TO_DATE:I = 0x2

.field private static final TAG:Ljava/lang/String; = "PIFUtils"


# direct methods
.method static constructor <clinit>()V
    .locals 9

    const-string v7, "com.google.android.safetycore"

    const-string v8, "com.google.android.googlequicksearchbox"

    const-string v0, "com.android.vending"

    const-string v1, "com.google.android.gms.unstable"

    const-string v2, "com.google.android.gms"

    const-string v3, "com.google.android.gms.persistent"

    const-string v4, "com.google.android.rkpdapp"

    const-string v5, "com.google.android.gsf"

    const-string v6, "com.google.android.contactkeys"

    filled-new-array/range {v0 .. v8}, [Ljava/lang/String;

    move-result-object v0

    sput-object v0, Lio/mesalabs/unica/settings/pif/PIFUtils;->GMS_FAMILY:[Ljava/lang/String;

    return-void
.end method

.method private constructor <init>()V
    .locals 0

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    return-void
.end method

.method public static clearPlayStoreData(Landroid/content/Context;)Z
    .locals 4

    const/4 v0, 0x0

    if-nez p0, :cond_4

    return v0

    :cond_4
    const-string v1, "activity"

    invoke-virtual {p0, v1}, Landroid/content/Context;->getSystemService(Ljava/lang/String;)Ljava/lang/Object;

    move-result-object v1

    check-cast v1, Landroid/app/ActivityManager;

    if-nez v1, :cond_f

    return v0

    :cond_f
    :try_start_f
    const-string v2, "com.android.vending"

    const/4 v3, 0x0

    invoke-virtual {v1, v2, v3}, Landroid/app/ActivityManager;->clearApplicationUserData(Ljava/lang/String;Landroid/content/pm/IPackageDataObserver;)Z

    move-result v1

    const-string v2, "string"

    if-eqz v1, :cond_1d

    const-string v3, "unica_pif_wipe_done"

    goto :goto_1f

    :cond_1d
    const-string v3, "unica_pif_toast_error"

    :goto_1f
    invoke-static {v2, v3}, Lio/mesalabs/unica/utils/Utils;->getResourceId(Ljava/lang/String;Ljava/lang/String;)I

    move-result v2

    invoke-static {p0, v2, v0}, Landroid/widget/Toast;->makeText(Landroid/content/Context;II)Landroid/widget/Toast;

    move-result-object v2

    invoke-virtual {v2}, Landroid/widget/Toast;->show()V
    :try_end_2a
    .catch Ljava/lang/RuntimeException; {:try_start_f .. :try_end_2a} :catch_2b

    return v1

    :catch_2b
    move-exception v1

    const-string v2, "PIFUtils"

    const-string v3, "Could not clear Play Store data"

    invoke-static {v2, v3, v1}, Landroid/util/Log;->w(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I

    const/4 v1, 0x4

    invoke-static {p0, v1}, Lio/mesalabs/unica/settings/pif/PIFUtils;->showToast(Landroid/content/Context;I)V

    return v0
.end method

.method public static confirmClearPlayStore(Landroid/content/Context;Ljava/lang/String;)V
    .locals 2

    invoke-static {p0}, Lio/mesalabs/unica/settings/pif/PIFUtils;->isUiContextAlive(Landroid/content/Context;)Z

    move-result v0

    if-nez v0, :cond_7

    return-void

    :cond_7
    :try_start_7
    new-instance v0, Landroid/app/AlertDialog$Builder;

    invoke-direct {v0, p0}, Landroid/app/AlertDialog$Builder;-><init>(Landroid/content/Context;)V

    const-string v1, "unica_pif_wipe_playstore_title"

    invoke-static {p0, v1}, Lio/mesalabs/unica/settings/pif/PIFUtils;->getStringRes(Landroid/content/Context;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v1

    invoke-virtual {v0, v1}, Landroid/app/AlertDialog$Builder;->setTitle(Ljava/lang/CharSequence;)Landroid/app/AlertDialog$Builder;

    move-result-object v0

    invoke-static {p0, p1}, Lio/mesalabs/unica/settings/pif/PIFUtils;->getStringRes(Landroid/content/Context;Ljava/lang/String;)Ljava/lang/String;

    move-result-object p1

    invoke-virtual {v0, p1}, Landroid/app/AlertDialog$Builder;->setMessage(Ljava/lang/CharSequence;)Landroid/app/AlertDialog$Builder;

    move-result-object p1

    const-string v0, "unica_pif_wipe_confirm"

    invoke-static {p0, v0}, Lio/mesalabs/unica/settings/pif/PIFUtils;->getStringRes(Landroid/content/Context;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    new-instance v1, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda2;

    invoke-direct {v1, p0}, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda2;-><init>(Landroid/content/Context;)V

    invoke-virtual {p1, v0, v1}, Landroid/app/AlertDialog$Builder;->setPositiveButton(Ljava/lang/CharSequence;Landroid/content/DialogInterface$OnClickListener;)Landroid/app/AlertDialog$Builder;

    move-result-object p1

    const-string v0, "unica_pif_dialog_cancel"

    invoke-static {p0, v0}, Lio/mesalabs/unica/settings/pif/PIFUtils;->getStringRes(Landroid/content/Context;Ljava/lang/String;)Ljava/lang/String;

    move-result-object p0

    const/4 v0, 0x0

    invoke-virtual {p1, p0, v0}, Landroid/app/AlertDialog$Builder;->setNegativeButton(Ljava/lang/CharSequence;Landroid/content/DialogInterface$OnClickListener;)Landroid/app/AlertDialog$Builder;

    move-result-object p0

    invoke-virtual {p0}, Landroid/app/AlertDialog$Builder;->show()Landroid/app/AlertDialog;
    :try_end_3b
    .catch Ljava/lang/RuntimeException; {:try_start_7 .. :try_end_3b} :catch_3c

    goto :goto_44

    :catch_3c
    move-exception p0

    const-string p1, "PIFUtils"

    const-string v0, "Could not show Play Store wipe confirmation dialog"

    invoke-static {p1, v0, p0}, Landroid/util/Log;->w(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I

    :goto_44
    return-void
.end method

.method private static defaultProfileIndex(Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;)I
    .locals 5

    const/4 v0, 0x0

    move v1, v0

    :goto_2
    iget-object v2, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->profiles:Ljava/util/List;

    invoke-interface {v2}, Ljava/util/List;->size()I

    move-result v2

    if-ge v1, v2, :cond_20

    iget-object v2, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->profiles:Ljava/util/List;

    invoke-interface {v2, v1}, Ljava/util/List;->get(I)Ljava/lang/Object;

    move-result-object v2

    check-cast v2, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;

    iget-object v2, v2, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->codename:Ljava/lang/String;

    const-string v3, "bluejay"

    invoke-virtual {v3, v2}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v2

    if-eqz v2, :cond_1d

    return v1

    :cond_1d
    add-int/lit8 v1, v1, 0x1

    goto :goto_2

    :cond_20
    iget-object v1, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->defaultCodename:Ljava/lang/String;

    if-eqz v1, :cond_41

    move v2, v0

    :goto_25
    iget-object v3, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->profiles:Ljava/util/List;

    invoke-interface {v3}, Ljava/util/List;->size()I

    move-result v3

    if-ge v2, v3, :cond_41

    iget-object v3, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->profiles:Ljava/util/List;

    invoke-interface {v3, v2}, Ljava/util/List;->get(I)Ljava/lang/Object;

    move-result-object v3

    check-cast v3, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;

    iget-object v3, v3, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->codename:Ljava/lang/String;

    invoke-virtual {v1, v3}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v3

    if-eqz v3, :cond_3e

    return v2

    :cond_3e
    add-int/lit8 v2, v2, 0x1

    goto :goto_25

    :cond_41
    iget-object v1, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->generationOrder:Ljava/util/List;

    invoke-interface {v1}, Ljava/util/List;->iterator()Ljava/util/Iterator;

    move-result-object v1

    :goto_47
    invoke-interface {v1}, Ljava/util/Iterator;->hasNext()Z

    move-result v2

    if-eqz v2, :cond_71

    invoke-interface {v1}, Ljava/util/Iterator;->next()Ljava/lang/Object;

    move-result-object v2

    check-cast v2, Ljava/lang/String;

    move v3, v0

    :goto_54
    iget-object v4, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->profiles:Ljava/util/List;

    invoke-interface {v4}, Ljava/util/List;->size()I

    move-result v4

    if-ge v3, v4, :cond_70

    iget-object v4, p0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->profiles:Ljava/util/List;

    invoke-interface {v4, v3}, Ljava/util/List;->get(I)Ljava/lang/Object;

    move-result-object v4

    check-cast v4, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;

    iget-object v4, v4, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->codename:Ljava/lang/String;

    invoke-virtual {v2, v4}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v4

    if-eqz v4, :cond_6d

    return v3

    :cond_6d
    add-int/lit8 v3, v3, 0x1

    goto :goto_54

    :cond_70
    goto :goto_47

    :cond_71
    return v0
.end method

.method private static discoverDevices(Landroid/content/Context;Landroidx/preference/Preference;)V
    .locals 2

    const/4 v0, 0x6

    invoke-static {p0, v0}, Lio/mesalabs/unica/settings/pif/PIFUtils;->showToast(Landroid/content/Context;I)V

    invoke-static {}, Lcom/android/settingslib/utils/ThreadUtils;->getUiThreadHandler()Landroid/os/Handler;

    move-result-object v0

    new-instance v1, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda6;

    invoke-direct {v1, v0, p0, p1}, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda6;-><init>(Landroid/os/Handler;Landroid/content/Context;Landroidx/preference/Preference;)V

    invoke-static {v1}, Lcom/android/settingslib/utils/ThreadUtils;->postOnBackgroundThread(Ljava/lang/Runnable;)Lcom/google/common/util/concurrent/ListenableFuture;

    return-void
.end method

.method private static downloadAndApply(Landroid/content/Context;Landroidx/preference/Preference;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;)V
    .locals 8

    const/4 v0, 0x7

    invoke-static {p0, v0}, Lio/mesalabs/unica/settings/pif/PIFUtils;->showToast(Landroid/content/Context;I)V

    invoke-static {}, Lcom/android/settingslib/utils/ThreadUtils;->getUiThreadHandler()Landroid/os/Handler;

    move-result-object v5

    new-instance v1, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda3;

    move-object v6, p0

    move-object v7, p1

    move-object v2, p2

    move-object v3, p3

    move-object v4, p4

    invoke-direct/range {v1 .. v7}, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda3;-><init>(Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;Landroid/os/Handler;Landroid/content/Context;Landroidx/preference/Preference;)V

    invoke-static {v1}, Lcom/android/settingslib/utils/ThreadUtils;->postOnBackgroundThread(Ljava/lang/Runnable;)Lcom/google/common/util/concurrent/ListenableFuture;

    return-void
.end method

.method public static getFormattedPIFVersion()Ljava/lang/CharSequence;
    .locals 4

    const-string v0, "persist.sys.pif.version"

    const-string v1, ""

    invoke-static {v0, v1}, Landroid/os/SemSystemProperties;->get(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    if-eqz v0, :cond_3f

    invoke-virtual {v0}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object v1

    invoke-virtual {v1}, Ljava/lang/String;->isEmpty()Z

    move-result v1

    if-eqz v1, :cond_15

    goto :goto_3f

    :cond_15
    const-string v1, "\\d{8}"

    invoke-virtual {v0, v1}, Ljava/lang/String;->matches(Ljava/lang/String;)Z

    move-result v1

    if-eqz v1, :cond_3e

    :try_start_1d
    new-instance v1, Ljava/text/SimpleDateFormat;

    const-string v2, "yyyyMMdd"

    sget-object v3, Ljava/util/Locale;->US:Ljava/util/Locale;

    invoke-direct {v1, v2, v3}, Ljava/text/SimpleDateFormat;-><init>(Ljava/lang/String;Ljava/util/Locale;)V

    invoke-virtual {v1, v0}, Ljava/text/SimpleDateFormat;->parse(Ljava/lang/String;)Ljava/util/Date;

    move-result-object v1

    invoke-static {}, Ljava/util/Locale;->getDefault()Ljava/util/Locale;

    move-result-object v2

    const-string v3, "dMMMMyyyy"

    invoke-static {v2, v3}, Landroid/text/format/DateFormat;->getBestDateTimePattern(Ljava/util/Locale;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v2

    invoke-static {v2, v1}, Landroid/text/format/DateFormat;->format(Ljava/lang/CharSequence;Ljava/util/Date;)Ljava/lang/CharSequence;

    move-result-object v1

    invoke-interface {v1}, Ljava/lang/CharSequence;->toString()Ljava/lang/String;

    move-result-object v0
    :try_end_3c
    .catch Ljava/text/ParseException; {:try_start_1d .. :try_end_3c} :catch_3d

    return-object v0

    :catch_3d
    move-exception v1

    :cond_3e
    return-object v0

    :cond_3f
    :goto_3f
    const-string v0, "persist.sys.pif.model"

    const-string v1, "null"

    invoke-static {v0, v1}, Landroid/os/SemSystemProperties;->get(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    const-string v2, "persist.sys.pif.id"

    invoke-static {v2, v1}, Landroid/os/SemSystemProperties;->get(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v2

    invoke-virtual {v1, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v3

    if-nez v3, :cond_77

    invoke-virtual {v1, v2}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v1

    if-nez v1, :cond_77

    new-instance v1, Ljava/lang/StringBuilder;

    invoke-direct {v1}, Ljava/lang/StringBuilder;-><init>()V

    invoke-virtual {v1, v0}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v0

    const-string v1, " ("

    invoke-virtual {v0, v1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v0

    invoke-virtual {v0, v2}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v0

    const-string v1, ")"

    invoke-virtual {v0, v1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v0

    invoke-virtual {v0}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v0

    return-object v0

    :cond_77
    const-string v0, "20261004"

    return-object v0
.end method

.method private static getStringRes(Landroid/content/Context;Ljava/lang/String;)Ljava/lang/String;
    .locals 1

    const-string v0, "string"

    invoke-static {v0, p1}, Lio/mesalabs/unica/utils/Utils;->getResourceId(Ljava/lang/String;Ljava/lang/String;)I

    move-result p1

    invoke-virtual {p0, p1}, Landroid/content/Context;->getString(I)Ljava/lang/String;

    move-result-object p0

    return-object p0
.end method

.method public static isPIFEnabled()Z
    .locals 2

    const-string v0, "persist.sys.unica.pif"

    const/4 v1, 0x1

    invoke-static {v0, v1}, Landroid/os/SemSystemProperties;->getBoolean(Ljava/lang/String;Z)Z

    move-result v0

    return v0
.end method

.method public static isPIFInstallable()Z
    .locals 1

    :try_start_0
    const-string v0, "io.mesalabs.unica.PlayIntegrityHooks"

    invoke-static {v0}, Ljava/lang/Class;->forName(Ljava/lang/String;)Ljava/lang/Class;
    :try_end_5
    .catch Ljava/lang/ClassNotFoundException; {:try_start_0 .. :try_end_5} :catch_7

    const/4 v0, 0x1

    return v0

    :catch_7
    move-exception v0

    const/4 v0, 0x0

    return v0
.end method

.method private static isUiContextAlive(Landroid/content/Context;)Z
    .locals 2

    const/4 v0, 0x0

    if-nez p0, :cond_4

    return v0

    :cond_4
    nop

    :goto_5
    instance-of v1, p0, Landroid/content/ContextWrapper;

    if-eqz v1, :cond_1c

    instance-of v1, p0, Landroid/app/Activity;

    if-nez v1, :cond_1c

    move-object v1, p0

    check-cast v1, Landroid/content/ContextWrapper;

    invoke-virtual {v1}, Landroid/content/ContextWrapper;->getBaseContext()Landroid/content/Context;

    move-result-object v1

    if-eqz v1, :cond_1c

    if-ne v1, p0, :cond_19

    goto :goto_1c

    :cond_19
    nop

    move-object p0, v1

    goto :goto_5

    :cond_1c
    :goto_1c
    instance-of v1, p0, Landroid/app/Activity;

    if-eqz v1, :cond_30

    check-cast p0, Landroid/app/Activity;

    invoke-virtual {p0}, Landroid/app/Activity;->isFinishing()Z

    move-result v1

    if-nez v1, :cond_2f

    invoke-virtual {p0}, Landroid/app/Activity;->isDestroyed()Z

    move-result p0

    if-nez p0, :cond_2f

    const/4 v0, 0x1

    :cond_2f
    return v0

    :cond_30
    return v0
.end method

.method public static killGMS(Landroid/content/Context;)V
    .locals 7

    if-nez p0, :cond_3

    return-void

    :cond_3
    const-string v0, "activity"

    invoke-virtual {p0, v0}, Landroid/content/Context;->getSystemService(Ljava/lang/String;)Ljava/lang/Object;

    move-result-object p0

    check-cast p0, Landroid/app/ActivityManager;

    if-nez p0, :cond_e

    return-void

    :cond_e
    sget-object v0, Lio/mesalabs/unica/settings/pif/PIFUtils;->GMS_FAMILY:[Ljava/lang/String;

    array-length v1, v0

    const/4 v2, 0x0

    :goto_12
    if-ge v2, v1, :cond_36

    aget-object v3, v0, v2

    :try_start_16
    invoke-virtual {p0, v3}, Landroid/app/ActivityManager;->forceStopPackage(Ljava/lang/String;)V
    :try_end_19
    .catch Ljava/lang/RuntimeException; {:try_start_16 .. :try_end_19} :catch_1a

    goto :goto_33

    :catch_1a
    move-exception v4

    new-instance v5, Ljava/lang/StringBuilder;

    invoke-direct {v5}, Ljava/lang/StringBuilder;-><init>()V

    const-string v6, "Could not stop "

    invoke-virtual {v5, v6}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v5

    invoke-virtual {v5, v3}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v3

    invoke-virtual {v3}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v3

    const-string v5, "PIFUtils"

    invoke-static {v5, v3, v4}, Landroid/util/Log;->w(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I

    :goto_33
    add-int/lit8 v2, v2, 0x1

    goto :goto_12

    :cond_36
    return-void
.end method

.method static synthetic lambda$confirmClearPlayStore$0(Landroid/content/Context;Landroid/content/DialogInterface;I)V
    .locals 0

    invoke-static {p0}, Lio/mesalabs/unica/settings/pif/PIFUtils;->clearPlayStoreData(Landroid/content/Context;)Z

    return-void
.end method

.method static synthetic lambda$discoverDevices$1(Landroid/content/Context;Landroidx/preference/Preference;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;)V
    .locals 0

    invoke-static {p0, p1, p2, p3}, Lio/mesalabs/unica/settings/pif/PIFUtils;->showDevicePicker(Landroid/content/Context;Landroidx/preference/Preference;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;)V

    return-void
.end method

.method static synthetic lambda$discoverDevices$2(Landroid/content/Context;)V
    .locals 1

    const/4 v0, 0x4

    invoke-static {p0, v0}, Lio/mesalabs/unica/settings/pif/PIFUtils;->showToast(Landroid/content/Context;I)V

    return-void
.end method

.method static synthetic lambda$discoverDevices$3(Landroid/os/Handler;Landroid/content/Context;Landroidx/preference/Preference;)V
    .locals 3

    :try_start_0
    new-instance v0, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;

    invoke-direct {v0}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;-><init>()V

    invoke-virtual {v0}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->discover()Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;

    move-result-object v1

    invoke-virtual {v1}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->withRecommended()Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;

    move-result-object v1

    new-instance v2, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda7;

    invoke-direct {v2, p1, p2, v0, v1}, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda7;-><init>(Landroid/content/Context;Landroidx/preference/Preference;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;)V

    invoke-virtual {p0, v2}, Landroid/os/Handler;->post(Ljava/lang/Runnable;)Z
    :try_end_15
    .catch Ljava/lang/Exception; {:try_start_0 .. :try_end_15} :catch_16

    goto :goto_26

    :catch_16
    move-exception p2

    const-string v0, "PIFUtils"

    const-string v1, "Failed to fetch Pixel fingerprint catalog"

    invoke-static {v0, v1, p2}, Landroid/util/Log;->e(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I

    new-instance p2, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda8;

    invoke-direct {p2, p1}, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda8;-><init>(Landroid/content/Context;)V

    invoke-virtual {p0, p2}, Landroid/os/Handler;->post(Ljava/lang/Runnable;)Z

    :goto_26
    return-void
.end method

.method static synthetic lambda$downloadAndApply$6(Lorg/json/JSONObject;Landroid/content/Context;Landroidx/preference/Preference;)V
    .locals 1

    :try_start_0
    invoke-static {p0}, Lio/mesalabs/unica/settings/pif/PIFUtils;->setPIFProps(Lorg/json/JSONObject;)V

    const/4 p0, 0x1

    invoke-static {p1, p0}, Lio/mesalabs/unica/settings/pif/PIFUtils;->showToast(Landroid/content/Context;I)V

    invoke-static {p1}, Lio/mesalabs/unica/settings/pif/PIFUtils;->killGMS(Landroid/content/Context;)V

    if-eqz p2, :cond_13

    invoke-static {}, Lio/mesalabs/unica/settings/pif/PIFUtils;->getFormattedPIFVersion()Ljava/lang/CharSequence;

    move-result-object p0

    invoke-virtual {p2, p0}, Landroidx/preference/Preference;->setSummary(Ljava/lang/CharSequence;)V

    :cond_13
    const-string p0, "unica_pif_wipe_playstore_message"

    invoke-static {p1, p0}, Lio/mesalabs/unica/settings/pif/PIFUtils;->confirmClearPlayStore(Landroid/content/Context;Ljava/lang/String;)V
    :try_end_18
    .catch Lorg/json/JSONException; {:try_start_0 .. :try_end_18} :catch_19

    goto :goto_25

    :catch_19
    move-exception p0

    const-string p2, "PIFUtils"

    const-string v0, "Failed to apply fetched PIF props"

    invoke-static {p2, v0, p0}, Landroid/util/Log;->e(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I

    const/4 p0, 0x4

    invoke-static {p1, p0}, Lio/mesalabs/unica/settings/pif/PIFUtils;->showToast(Landroid/content/Context;I)V

    :goto_25
    return-void
.end method

.method static synthetic lambda$downloadAndApply$7(Landroid/content/Context;)V
    .locals 1

    const/4 v0, 0x4

    invoke-static {p0, v0}, Lio/mesalabs/unica/settings/pif/PIFUtils;->showToast(Landroid/content/Context;I)V

    return-void
.end method

.method static synthetic lambda$downloadAndApply$8(Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;Landroid/os/Handler;Landroid/content/Context;Landroidx/preference/Preference;)V
    .locals 1

    :try_start_0
    sget-object v0, Landroid/os/Build$VERSION;->RELEASE:Ljava/lang/String;

    invoke-virtual {p0, p1, p2, v0}, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;->download(Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;Ljava/lang/String;)Lorg/json/JSONObject;

    move-result-object p0

    new-instance p1, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda0;

    invoke-direct {p1, p0, p4, p5}, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda0;-><init>(Lorg/json/JSONObject;Landroid/content/Context;Landroidx/preference/Preference;)V

    invoke-virtual {p3, p1}, Landroid/os/Handler;->post(Ljava/lang/Runnable;)Z
    :try_end_e
    .catch Ljava/lang/Exception; {:try_start_0 .. :try_end_e} :catch_f

    goto :goto_1f

    :catch_f
    move-exception p0

    const-string p1, "PIFUtils"

    const-string p2, "Failed to prepare Pixel profile"

    invoke-static {p1, p2, p0}, Landroid/util/Log;->e(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I

    new-instance p0, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda1;

    invoke-direct {p0, p4}, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda1;-><init>(Landroid/content/Context;)V

    invoke-virtual {p3, p0}, Landroid/os/Handler;->post(Ljava/lang/Runnable;)Z

    :goto_1f
    return-void
.end method

.method static synthetic lambda$showDevicePicker$4([ILandroid/content/DialogInterface;I)V
    .locals 0

    const/4 p1, 0x0

    aput p2, p0, p1

    return-void
.end method

.method static synthetic lambda$showDevicePicker$5(Landroid/content/Context;Landroidx/preference/Preference;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;[ILandroid/content/DialogInterface;I)V
    .locals 0

    iget-object p5, p3, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->profiles:Ljava/util/List;

    const/4 p6, 0x0

    aget p4, p4, p6

    invoke-interface {p5, p4}, Ljava/util/List;->get(I)Ljava/lang/Object;

    move-result-object p4

    check-cast p4, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;

    invoke-static {p0, p1, p2, p3, p4}, Lio/mesalabs/unica/settings/pif/PIFUtils;->downloadAndApply(Landroid/content/Context;Landroidx/preference/Preference;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;)V

    return-void
.end method

.method public static loadCustomPropsFromUri(Landroid/content/Context;Landroidx/preference/Preference;Landroid/net/Uri;)V
    .locals 1

    :try_start_0
    invoke-virtual {p0}, Landroid/content/Context;->getContentResolver()Landroid/content/ContentResolver;

    move-result-object v0

    invoke-virtual {v0, p2}, Landroid/content/ContentResolver;->openInputStream(Landroid/net/Uri;)Ljava/io/InputStream;

    move-result-object p2

    if-nez p2, :cond_10

    if-eqz p2, :cond_f

    invoke-virtual {p2}, Ljava/io/InputStream;->close()V
    :try_end_f
    .catch Ljava/lang/Exception; {:try_start_0 .. :try_end_f} :catch_4c

    :cond_f
    return-void

    :cond_10
    :try_start_10
    invoke-static {p2}, Lio/mesalabs/unica/settings/pif/PIFUtils;->readBounded(Ljava/io/InputStream;)[B

    move-result-object v0
    :try_end_14
    .catchall {:try_start_10 .. :try_end_14} :catchall_40

    if-eqz p2, :cond_19

    :try_start_16
    invoke-virtual {p2}, Ljava/io/InputStream;->close()V
    :try_end_19
    .catch Ljava/lang/Exception; {:try_start_16 .. :try_end_19} :catch_4c

    :cond_19
    :try_start_19
    sget-object p2, Landroid/os/Build$VERSION;->RELEASE:Ljava/lang/String;

    invoke-static {v0, p2}, Lio/mesalabs/unica/settings/pif/PifImport;->normalizeJson([BLjava/lang/String;)Lorg/json/JSONObject;

    move-result-object p2
    :try_end_1f
    .catch Ljava/lang/Exception; {:try_start_19 .. :try_end_1f} :catch_20

    goto :goto_27

    :catch_20
    move-exception p2

    :try_start_21
    sget-object p2, Landroid/os/Build$VERSION;->RELEASE:Ljava/lang/String;

    invoke-static {v0, p2}, Lio/mesalabs/unica/settings/pif/PifImport;->normalizeProperties([BLjava/lang/String;)Lorg/json/JSONObject;

    move-result-object p2

    :goto_27
    invoke-static {p2}, Lio/mesalabs/unica/settings/pif/PIFUtils;->setPIFProps(Lorg/json/JSONObject;)V

    const/4 p2, 0x3

    invoke-static {p0, p2}, Lio/mesalabs/unica/settings/pif/PIFUtils;->showToast(Landroid/content/Context;I)V

    invoke-static {p0}, Lio/mesalabs/unica/settings/pif/PIFUtils;->killGMS(Landroid/content/Context;)V

    if-eqz p1, :cond_3a

    invoke-static {}, Lio/mesalabs/unica/settings/pif/PIFUtils;->getFormattedPIFVersion()Ljava/lang/CharSequence;

    move-result-object p2

    invoke-virtual {p1, p2}, Landroidx/preference/Preference;->setSummary(Ljava/lang/CharSequence;)V

    :cond_3a
    const-string p1, "unica_pif_wipe_playstore_message"

    invoke-static {p0, p1}, Lio/mesalabs/unica/settings/pif/PIFUtils;->confirmClearPlayStore(Landroid/content/Context;Ljava/lang/String;)V
    :try_end_3f
    .catch Ljava/lang/Exception; {:try_start_21 .. :try_end_3f} :catch_4c

    goto :goto_58

    :catchall_40
    move-exception p1

    if-eqz p2, :cond_4b

    :try_start_43
    invoke-virtual {p2}, Ljava/io/InputStream;->close()V
    :try_end_46
    .catchall {:try_start_43 .. :try_end_46} :catchall_47

    goto :goto_4b

    :catchall_47
    move-exception p2

    :try_start_48
    invoke-virtual {p1, p2}, Ljava/lang/Throwable;->addSuppressed(Ljava/lang/Throwable;)V

    :cond_4b
    :goto_4b
    throw p1
    :try_end_4c
    .catch Ljava/lang/Exception; {:try_start_48 .. :try_end_4c} :catch_4c

    :catch_4c
    move-exception p1

    const-string p2, "PIFUtils"

    const-string v0, "Failed to import custom PIF file"

    invoke-static {p2, v0, p1}, Landroid/util/Log;->e(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I

    const/4 p1, 0x5

    invoke-static {p0, p1}, Lio/mesalabs/unica/settings/pif/PIFUtils;->showToast(Landroid/content/Context;I)V

    :goto_58
    return-void
.end method

.method private static readBounded(Ljava/io/InputStream;)[B
    .locals 5
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Ljava/lang/Exception;
        }
    .end annotation

    new-instance v0, Ljava/io/ByteArrayOutputStream;

    invoke-direct {v0}, Ljava/io/ByteArrayOutputStream;-><init>()V

    const/16 v1, 0x1000

    new-array v1, v1, [B

    :goto_9
    invoke-virtual {p0, v1}, Ljava/io/InputStream;->read([B)I

    move-result v2

    const/4 v3, -0x1

    if-eq v2, v3, :cond_26

    invoke-virtual {v0}, Ljava/io/ByteArrayOutputStream;->size()I

    move-result v3

    add-int/2addr v3, v2

    const/high16 v4, 0x20000

    if-gt v3, v4, :cond_1e

    const/4 v3, 0x0

    invoke-virtual {v0, v1, v3, v2}, Ljava/io/ByteArrayOutputStream;->write([BII)V

    goto :goto_9

    :cond_1e
    new-instance p0, Ljava/lang/IllegalArgumentException;

    const-string v0, "PIF file exceeds 128 KiB limit"

    invoke-direct {p0, v0}, Ljava/lang/IllegalArgumentException;-><init>(Ljava/lang/String;)V

    throw p0

    :cond_26
    invoke-virtual {v0}, Ljava/io/ByteArrayOutputStream;->toByteArray()[B

    move-result-object p0

    return-object p0
.end method

.method private static setPIFProps(Lorg/json/JSONObject;)V
    .locals 3
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Lorg/json/JSONException;
        }
    .end annotation

    const-string v0, "VERSION"

    const-string v1, "Custom"

    invoke-virtual {p0, v0, v1}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    const-string v1, "persist.sys.pif.version"

    invoke-static {v1, v0}, Landroid/os/SemSystemProperties;->set(Ljava/lang/String;Ljava/lang/String;)V

    const-string v0, "PRODUCT"

    const-string v1, "null"

    invoke-virtual {p0, v0, v1}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    const-string v2, "persist.sys.pif.product"

    invoke-static {v2, v0}, Landroid/os/SemSystemProperties;->set(Ljava/lang/String;Ljava/lang/String;)V

    const-string v0, "DEVICE"

    invoke-virtual {p0, v0, v1}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    const-string v2, "persist.sys.pif.device"

    invoke-static {v2, v0}, Landroid/os/SemSystemProperties;->set(Ljava/lang/String;Ljava/lang/String;)V

    const-string v0, "MANUFACTURER"

    invoke-virtual {p0, v0, v1}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    const-string v2, "persist.sys.pif.manufacturer"

    invoke-static {v2, v0}, Landroid/os/SemSystemProperties;->set(Ljava/lang/String;Ljava/lang/String;)V

    const-string v0, "BRAND"

    invoke-virtual {p0, v0, v1}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    const-string v2, "persist.sys.pif.brand"

    invoke-static {v2, v0}, Landroid/os/SemSystemProperties;->set(Ljava/lang/String;Ljava/lang/String;)V

    const-string v0, "MODEL"

    invoke-virtual {p0, v0, v1}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    const-string v2, "persist.sys.pif.model"

    invoke-static {v2, v0}, Landroid/os/SemSystemProperties;->set(Ljava/lang/String;Ljava/lang/String;)V

    const-string v0, "RELEASE"

    invoke-virtual {p0, v0, v1}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    const-string v2, "persist.sys.pif.release"

    invoke-static {v2, v0}, Landroid/os/SemSystemProperties;->set(Ljava/lang/String;Ljava/lang/String;)V

    const-string v0, "INCREMENTAL"

    invoke-virtual {p0, v0, v1}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    const-string v2, "persist.sys.pif.incremental"

    invoke-static {v2, v0}, Landroid/os/SemSystemProperties;->set(Ljava/lang/String;Ljava/lang/String;)V

    const-string v0, "ID"

    invoke-virtual {p0, v0, v1}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    const-string v2, "persist.sys.pif.id"

    invoke-static {v2, v0}, Landroid/os/SemSystemProperties;->set(Ljava/lang/String;Ljava/lang/String;)V

    const-string v0, "TYPE"

    invoke-virtual {p0, v0, v1}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    const-string v2, "persist.sys.pif.type"

    invoke-static {v2, v0}, Landroid/os/SemSystemProperties;->set(Ljava/lang/String;Ljava/lang/String;)V

    const-string v0, "TAGS"

    invoke-virtual {p0, v0, v1}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    const-string v2, "persist.sys.pif.tags"

    invoke-static {v2, v0}, Landroid/os/SemSystemProperties;->set(Ljava/lang/String;Ljava/lang/String;)V

    const-string v0, "SECURITY_PATCH"

    invoke-virtual {p0, v0, v1}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    const-string v2, "persist.sys.pif.security_patch"

    invoke-static {v2, v0}, Landroid/os/SemSystemProperties;->set(Ljava/lang/String;Ljava/lang/String;)V

    const-string v0, "FIRST_API_LEVEL"

    invoke-virtual {p0, v0, v1}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    const-string v2, "persist.sys.pif.first_api_level"

    invoke-static {v2, v0}, Landroid/os/SemSystemProperties;->set(Ljava/lang/String;Ljava/lang/String;)V

    const-string v0, "HARDWARE"

    invoke-virtual {p0, v0, v1}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    const-string v2, "persist.sys.pif.hardware"

    invoke-static {v2, v0}, Landroid/os/SemSystemProperties;->set(Ljava/lang/String;Ljava/lang/String;)V

    const-string v0, "SDK_INT"

    invoke-virtual {p0, v0, v1}, Lorg/json/JSONObject;->optString(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    const-string v1, "persist.sys.pif.sdk_int"

    invoke-static {v1, v0}, Landroid/os/SemSystemProperties;->set(Ljava/lang/String;Ljava/lang/String;)V

    const-string v0, "FINGERPRINT"

    invoke-virtual {p0, v0}, Lorg/json/JSONObject;->getString(Ljava/lang/String;)Ljava/lang/String;

    move-result-object p0

    const-string v0, "persist.sys.pif.fingerprint"

    invoke-static {v0, p0}, Landroid/os/SemSystemProperties;->set(Ljava/lang/String;Ljava/lang/String;)V

    const-string p0, "persist.sys.unica.pif_profile_recommended"

    const-string v0, "1"

    invoke-static {p0, v0}, Landroid/os/SemSystemProperties;->set(Ljava/lang/String;Ljava/lang/String;)V

    return-void
.end method

.method private static showDevicePicker(Landroid/content/Context;Landroidx/preference/Preference;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;)V
    .locals 10

    invoke-static {p0}, Lio/mesalabs/unica/settings/pif/PIFUtils;->isUiContextAlive(Landroid/content/Context;)Z

    move-result v0

    if-nez v0, :cond_7

    return-void

    :cond_7
    const-string v0, "unica_pif_recommended"

    invoke-static {p0, v0}, Lio/mesalabs/unica/settings/pif/PIFUtils;->getStringRes(Landroid/content/Context;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    invoke-static {p3}, Lio/mesalabs/unica/settings/pif/PIFUtils;->defaultProfileIndex(Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;)I

    move-result v1

    iget-object v2, p3, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->profiles:Ljava/util/List;

    invoke-interface {v2}, Ljava/util/List;->size()I

    move-result v2

    new-array v2, v2, [Ljava/lang/String;

    const/4 v3, 0x0

    :goto_1a
    iget-object v4, p3, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->profiles:Ljava/util/List;

    invoke-interface {v4}, Ljava/util/List;->size()I

    move-result v4

    if-ge v3, v4, :cond_6c

    iget-object v4, p3, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;->profiles:Ljava/util/List;

    invoke-interface {v4, v3}, Ljava/util/List;->get(I)Ljava/lang/Object;

    move-result-object v4

    check-cast v4, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;

    iget-object v5, v4, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->model:Ljava/lang/String;

    iget-object v4, v4, Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Profile;->codename:Ljava/lang/String;

    if-ne v3, v1, :cond_44

    new-instance v6, Ljava/lang/StringBuilder;

    invoke-direct {v6}, Ljava/lang/StringBuilder;-><init>()V

    const-string v7, " \u00b7 "

    invoke-virtual {v6, v7}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v6

    invoke-virtual {v6, v0}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v6

    invoke-virtual {v6}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v6

    goto :goto_46

    :cond_44
    const-string v6, ""

    :goto_46
    new-instance v7, Ljava/lang/StringBuilder;

    invoke-direct {v7}, Ljava/lang/StringBuilder;-><init>()V

    invoke-virtual {v7, v5}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v5

    const-string v7, " ("

    invoke-virtual {v5, v7}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v5

    invoke-virtual {v5, v4}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v4

    const-string v5, ")"

    invoke-virtual {v4, v5}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v4

    invoke-virtual {v4, v6}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v4

    invoke-virtual {v4}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v4

    aput-object v4, v2, v3

    add-int/lit8 v3, v3, 0x1

    goto :goto_1a

    :cond_6c
    filled-new-array {v1}, [I

    move-result-object v9

    new-instance v0, Landroid/app/AlertDialog$Builder;

    invoke-direct {v0, p0}, Landroid/app/AlertDialog$Builder;-><init>(Landroid/content/Context;)V

    const-string v3, "unica_pif_device_title"

    invoke-static {p0, v3}, Lio/mesalabs/unica/settings/pif/PIFUtils;->getStringRes(Landroid/content/Context;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v3

    invoke-virtual {v0, v3}, Landroid/app/AlertDialog$Builder;->setTitle(Ljava/lang/CharSequence;)Landroid/app/AlertDialog$Builder;

    move-result-object v0

    new-instance v3, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda4;

    invoke-direct {v3, v9}, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda4;-><init>([I)V

    invoke-virtual {v0, v2, v1, v3}, Landroid/app/AlertDialog$Builder;->setSingleChoiceItems([Ljava/lang/CharSequence;ILandroid/content/DialogInterface$OnClickListener;)Landroid/app/AlertDialog$Builder;

    move-result-object v0

    new-instance v4, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda5;

    move-object v5, p0

    move-object v6, p1

    move-object v7, p2

    move-object v8, p3

    invoke-direct/range {v4 .. v9}, Lio/mesalabs/unica/settings/pif/PIFUtils$$ExternalSyntheticLambda5;-><init>(Landroid/content/Context;Landroidx/preference/Preference;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher;Lio/mesalabs/unica/settings/pif/PixelBetaFetcher$Catalog;[I)V

    const p0, 0x104000a

    invoke-virtual {v0, p0, v4}, Landroid/app/AlertDialog$Builder;->setPositiveButton(ILandroid/content/DialogInterface$OnClickListener;)Landroid/app/AlertDialog$Builder;

    move-result-object p0

    const-string p1, "unica_pif_dialog_cancel"

    invoke-static {v5, p1}, Lio/mesalabs/unica/settings/pif/PIFUtils;->getStringRes(Landroid/content/Context;Ljava/lang/String;)Ljava/lang/String;

    move-result-object p1

    const/4 p2, 0x0

    invoke-virtual {p0, p1, p2}, Landroid/app/AlertDialog$Builder;->setNegativeButton(Ljava/lang/CharSequence;Landroid/content/DialogInterface$OnClickListener;)Landroid/app/AlertDialog$Builder;

    move-result-object p0

    invoke-virtual {p0}, Landroid/app/AlertDialog$Builder;->show()Landroid/app/AlertDialog;

    return-void
.end method

.method private static showToast(Landroid/content/Context;I)V
    .locals 1

    packed-switch p1, :pswitch_data_32

    return-void

    :pswitch_4
    nop

    const-string p1, "unica_pif_toast_downloading"

    goto :goto_23

    :pswitch_8
    nop

    const-string p1, "unica_pif_toast_fetching_devices"

    goto :goto_23

    :pswitch_c
    nop

    const-string p1, "unica_pif_toast_error_custom"

    goto :goto_23

    :pswitch_10
    nop

    const-string p1, "unica_pif_toast_error"

    goto :goto_23

    :pswitch_14
    nop

    const-string p1, "unica_pif_toast_custom"

    goto :goto_23

    :pswitch_18
    nop

    const-string p1, "unica_pif_toast_up_to_date"

    goto :goto_23

    :pswitch_1c
    nop

    const-string p1, "unica_pif_toast_updated"

    goto :goto_23

    :pswitch_20
    nop

    const-string p1, "unica_pif_toast_checking"

    :goto_23
    const-string v0, "string"

    invoke-static {v0, p1}, Lio/mesalabs/unica/utils/Utils;->getResourceId(Ljava/lang/String;Ljava/lang/String;)I

    move-result p1

    const/4 v0, 0x0

    invoke-static {p0, p1, v0}, Landroid/widget/Toast;->makeText(Landroid/content/Context;II)Landroid/widget/Toast;

    move-result-object p0

    invoke-virtual {p0}, Landroid/widget/Toast;->show()V

    return-void

    :pswitch_data_32
    .packed-switch 0x0
        :pswitch_20
        :pswitch_1c
        :pswitch_18
        :pswitch_14
        :pswitch_10
        :pswitch_c
        :pswitch_8
        :pswitch_4
    .end packed-switch
.end method

.method public static updatePIF(Landroid/content/Context;Landroidx/preference/Preference;)V
    .locals 1

    invoke-static {p0}, Lio/mesalabs/unica/settings/pif/PIFUtils;->isUiContextAlive(Landroid/content/Context;)Z

    move-result v0

    if-nez v0, :cond_7

    return-void

    :cond_7
    invoke-static {p0, p1}, Lio/mesalabs/unica/settings/pif/PIFUtils;->discoverDevices(Landroid/content/Context;Landroidx/preference/Preference;)V

    return-void
.end method
