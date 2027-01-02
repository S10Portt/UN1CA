.class public final Lio/mesalabs/unica/settings/keybox/KeyboxUtils;
.super Ljava/lang/Object;
.source "KeyboxUtils.java"


# static fields
.field private static final REVOCATION_LIST_URL:Ljava/lang/String; = "https://android.googleapis.com/attestation/status"

.field private static final STATUS_ERROR:I = 0x1

.field private static final STATUS_ERROR_XML:I = 0x2

.field private static final STATUS_LOADED:I = 0x0

.field private static final STATUS_NOT_VALID:I = 0x3

.field private static final TAG:Ljava/lang/String; = "KeyboxUtils"


# direct methods
.method private constructor <init>()V
    .locals 0

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    return-void
.end method

.method public static hasKeyboxData(Landroid/content/Context;)Z
    .locals 1

    invoke-virtual {p0}, Landroid/content/Context;->getContentResolver()Landroid/content/ContentResolver;

    move-result-object p0

    const-string v0, "unica_keybox_data"

    invoke-static {p0, v0}, Landroid/provider/Settings$Secure;->getString(Landroid/content/ContentResolver;Ljava/lang/String;)Ljava/lang/String;

    move-result-object p0

    if-eqz p0, :cond_18

    invoke-virtual {p0}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object p0

    invoke-virtual {p0}, Ljava/lang/String;->isEmpty()Z

    move-result p0

    if-nez p0, :cond_18

    const/4 p0, 0x1

    goto :goto_19

    :cond_18
    const/4 p0, 0x0

    :goto_19
    return p0
.end method

.method public static isKeyboxInstallable()Z
    .locals 1

    :try_start_0
    const-string v0, "io.mesalabs.unica.KeyboxImitationHooks"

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

.method public static isKeyboxSpoofEnabled()Z
    .locals 2

    const-string v0, "persist.sys.unica.keybox"

    const/4 v1, 0x0

    invoke-static {v0, v1}, Landroid/os/SemSystemProperties;->getBoolean(Ljava/lang/String;Z)Z

    move-result v0

    return v0
.end method

.method static synthetic lambda$setKeyboxPrefSummary$0(ILandroidx/preference/Preference;Landroid/content/Context;)V
    .locals 6

    const-string v0, "unica_keybox_status_loaded"

    const-string v1, "string"

    invoke-static {v1, v0}, Lio/mesalabs/unica/utils/Utils;->getResourceId(Ljava/lang/String;Ljava/lang/String;)I

    move-result v0

    const-string v2, "sec_widget_color_primary"

    const-string v3, "color"

    invoke-static {v3, v2}, Lio/mesalabs/unica/utils/Utils;->getResourceId(Ljava/lang/String;Ljava/lang/String;)I

    move-result v2

    if-nez p0, :cond_19

    const-string p0, "unica_keybox_status_valid"

    invoke-static {v1, p0}, Lio/mesalabs/unica/utils/Utils;->getResourceId(Ljava/lang/String;Ljava/lang/String;)I

    move-result v0

    goto :goto_36

    :cond_19
    const/4 v4, 0x1

    const-string v5, "sesl_date_picker_sunday_number_text_color_light"

    if-ne p0, v4, :cond_29

    const-string p0, "unica_keybox_status_revoked"

    invoke-static {v1, p0}, Lio/mesalabs/unica/utils/Utils;->getResourceId(Ljava/lang/String;Ljava/lang/String;)I

    move-result v0

    invoke-static {v3, v5}, Lio/mesalabs/unica/utils/Utils;->getResourceId(Ljava/lang/String;Ljava/lang/String;)I

    move-result v2

    goto :goto_36

    :cond_29
    const/4 v4, 0x2

    if-ne p0, v4, :cond_36

    const-string p0, "unica_keybox_status_expired"

    invoke-static {v1, p0}, Lio/mesalabs/unica/utils/Utils;->getResourceId(Ljava/lang/String;Ljava/lang/String;)I

    move-result v0

    invoke-static {v3, v5}, Lio/mesalabs/unica/utils/Utils;->getResourceId(Ljava/lang/String;Ljava/lang/String;)I

    move-result v2

    :cond_36
    :goto_36
    if-eqz p1, :cond_46

    invoke-virtual {p2, v0}, Landroid/content/Context;->getString(I)Ljava/lang/String;

    move-result-object p0

    invoke-virtual {p1, p0}, Landroidx/preference/Preference;->setSummary(Ljava/lang/CharSequence;)V

    invoke-virtual {p2, v2}, Landroid/content/Context;->getColor(I)I

    move-result p0

    invoke-virtual {p1, p0}, Landroidx/preference/Preference;->seslSetSummaryColor(I)V

    :cond_46
    return-void
.end method

.method static synthetic lambda$setKeyboxPrefSummary$1(Landroid/content/Context;Landroid/os/Handler;Landroidx/preference/Preference;)V
    .locals 2

    invoke-static {p0}, Lio/mesalabs/unica/settings/keybox/KeyboxUtils;->verifyKeybox(Landroid/content/Context;)I

    move-result v0

    new-instance v1, Lio/mesalabs/unica/settings/keybox/KeyboxUtils$$ExternalSyntheticLambda1;

    invoke-direct {v1, v0, p2, p0}, Lio/mesalabs/unica/settings/keybox/KeyboxUtils$$ExternalSyntheticLambda1;-><init>(ILandroidx/preference/Preference;Landroid/content/Context;)V

    invoke-virtual {p1, v1}, Landroid/os/Handler;->post(Ljava/lang/Runnable;)Z

    return-void
.end method

.method private static parseCertificate(Ljava/lang/String;)Ljava/security/cert/X509Certificate;
    .locals 3
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Ljava/lang/Exception;
        }
    .end annotation

    nop

    const-string v0, "-----BEGIN [^-]+-----"

    const-string v1, ""

    invoke-virtual {p0, v0, v1}, Ljava/lang/String;->replaceAll(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object p0

    const-string v0, "-----END [^-]+-----"

    invoke-virtual {p0, v0, v1}, Ljava/lang/String;->replaceAll(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object p0

    const-string v0, "\\s+"

    invoke-virtual {p0, v0, v1}, Ljava/lang/String;->replaceAll(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object p0

    const-string v0, "X.509"

    invoke-static {v0}, Ljava/security/cert/CertificateFactory;->getInstance(Ljava/lang/String;)Ljava/security/cert/CertificateFactory;

    move-result-object v0

    new-instance v1, Ljava/io/ByteArrayInputStream;

    const/4 v2, 0x0

    invoke-static {p0, v2}, Landroid/util/Base64;->decode(Ljava/lang/String;I)[B

    move-result-object p0

    invoke-direct {v1, p0}, Ljava/io/ByteArrayInputStream;-><init>([B)V

    invoke-virtual {v0, v1}, Ljava/security/cert/CertificateFactory;->generateCertificate(Ljava/io/InputStream;)Ljava/security/cert/Certificate;

    move-result-object p0

    check-cast p0, Ljava/security/cert/X509Certificate;

    return-object p0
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

    if-eq v2, v3, :cond_28

    invoke-virtual {v0}, Ljava/io/ByteArrayOutputStream;->size()I

    move-result v3

    add-int/2addr v3, v2

    const/high16 v4, 0x20000

    if-gt v3, v4, :cond_1e

    const/4 v3, 0x0

    invoke-virtual {v0, v1, v3, v2}, Ljava/io/ByteArrayOutputStream;->write([BII)V

    goto :goto_9

    :cond_1e
    new-instance p0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;

    const-string v0, "K01"

    const-string v1, "Keybox exceeds 128 KiB limit"

    invoke-direct {p0, v0, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;-><init>(Ljava/lang/String;Ljava/lang/String;)V

    throw p0

    :cond_28
    invoke-virtual {v0}, Ljava/io/ByteArrayOutputStream;->toByteArray()[B

    move-result-object p0

    return-object p0
.end method

.method public static setKeyboxData(Landroid/content/Context;Landroid/net/Uri;)V
    .locals 4

    const-string v0, "KeyboxUtils"

    const/4 v1, 0x1

    :try_start_3
    invoke-virtual {p0}, Landroid/content/Context;->getContentResolver()Landroid/content/ContentResolver;

    move-result-object v2

    invoke-virtual {v2, p1}, Landroid/content/ContentResolver;->openInputStream(Landroid/net/Uri;)Ljava/io/InputStream;

    move-result-object p1
    :try_end_b
    .catch Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid; {:try_start_3 .. :try_end_b} :catch_6d
    .catch Ljava/lang/Exception; {:try_start_3 .. :try_end_b} :catch_4a

    if-nez p1, :cond_16

    :try_start_d
    invoke-static {p0, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxUtils;->showToast(Landroid/content/Context;I)V
    :try_end_10
    .catchall {:try_start_d .. :try_end_10} :catchall_3e

    if-eqz p1, :cond_15

    :try_start_12
    invoke-virtual {p1}, Ljava/io/InputStream;->close()V
    :try_end_15
    .catch Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid; {:try_start_12 .. :try_end_15} :catch_6d
    .catch Ljava/lang/Exception; {:try_start_12 .. :try_end_15} :catch_4a

    :cond_15
    return-void

    :cond_16
    :try_start_16
    invoke-static {p1}, Lio/mesalabs/unica/settings/keybox/KeyboxUtils;->readBounded(Ljava/io/InputStream;)[B

    move-result-object v2
    :try_end_1a
    .catchall {:try_start_16 .. :try_end_1a} :catchall_3e

    if-eqz p1, :cond_1f

    :try_start_1c
    invoke-virtual {p1}, Ljava/io/InputStream;->close()V

    :cond_1f
    invoke-static {v2}, Lio/mesalabs/unica/settings/keybox/KeyboxImport;->decode([B)Ljava/lang/String;

    move-result-object p1

    invoke-static {p1, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxImport;->normalize(Ljava/lang/String;Z)Ljava/lang/String;

    move-result-object p1

    invoke-virtual {p0}, Landroid/content/Context;->getContentResolver()Landroid/content/ContentResolver;

    move-result-object v2

    const-string v3, "unica_keybox_data"

    invoke-static {v2, v3, p1}, Landroid/provider/Settings$Secure;->putString(Landroid/content/ContentResolver;Ljava/lang/String;Ljava/lang/String;)Z

    const/4 p1, 0x0

    invoke-static {p0, p1}, Lio/mesalabs/unica/settings/keybox/KeyboxUtils;->showToast(Landroid/content/Context;I)V

    invoke-static {p0}, Lio/mesalabs/unica/settings/pif/PIFUtils;->killGMS(Landroid/content/Context;)V

    const-string p1, "unica_keybox_wipe_playstore_message"

    invoke-static {p0, p1}, Lio/mesalabs/unica/settings/pif/PIFUtils;->confirmClearPlayStore(Landroid/content/Context;Ljava/lang/String;)V
    :try_end_3c
    .catch Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid; {:try_start_1c .. :try_end_3c} :catch_6d
    .catch Ljava/lang/Exception; {:try_start_1c .. :try_end_3c} :catch_4a

    goto/16 :goto_b8

    :catchall_3e
    move-exception v2

    if-eqz p1, :cond_49

    :try_start_41
    invoke-virtual {p1}, Ljava/io/InputStream;->close()V
    :try_end_44
    .catchall {:try_start_41 .. :try_end_44} :catchall_45

    goto :goto_49

    :catchall_45
    move-exception p1

    :try_start_46
    invoke-virtual {v2, p1}, Ljava/lang/Throwable;->addSuppressed(Ljava/lang/Throwable;)V

    :cond_49
    :goto_49
    throw v2
    :try_end_4a
    .catch Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid; {:try_start_46 .. :try_end_4a} :catch_6d
    .catch Ljava/lang/Exception; {:try_start_46 .. :try_end_4a} :catch_4a

    :catch_4a
    move-exception p1

    invoke-virtual {p1}, Ljava/lang/Object;->getClass()Ljava/lang/Class;

    move-result-object p1

    invoke-virtual {p1}, Ljava/lang/Class;->getSimpleName()Ljava/lang/String;

    move-result-object p1

    new-instance v2, Ljava/lang/StringBuilder;

    invoke-direct {v2}, Ljava/lang/StringBuilder;-><init>()V

    const-string v3, "Keybox import failed: "

    invoke-virtual {v2, v3}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v2

    invoke-virtual {v2, p1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object p1

    invoke-virtual {p1}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object p1

    invoke-static {v0, p1}, Landroid/util/Log;->w(Ljava/lang/String;Ljava/lang/String;)I

    invoke-static {p0, v1}, Lio/mesalabs/unica/settings/keybox/KeyboxUtils;->showToast(Landroid/content/Context;I)V

    goto :goto_b9

    :catch_6d
    move-exception p1

    iget-object v1, p1, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;->code:Ljava/lang/String;

    new-instance v2, Ljava/lang/StringBuilder;

    invoke-direct {v2}, Ljava/lang/StringBuilder;-><init>()V

    const-string v3, "Keybox validation failed: "

    invoke-virtual {v2, v3}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v2

    invoke-virtual {v2, v1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    invoke-virtual {v1}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v1

    invoke-static {v0, v1}, Landroid/util/Log;->w(Ljava/lang/String;Ljava/lang/String;)I

    const-string v0, "K02"

    iget-object v1, p1, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;->code:Ljava/lang/String;

    invoke-virtual {v0, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v0

    if-nez v0, :cond_b4

    const-string v0, "K03"

    iget-object v1, p1, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;->code:Ljava/lang/String;

    invoke-virtual {v0, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v0

    if-nez v0, :cond_b4

    const-string v0, "K04"

    iget-object v1, p1, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;->code:Ljava/lang/String;

    invoke-virtual {v0, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v0

    if-nez v0, :cond_b4

    const-string v0, "K14"

    iget-object p1, p1, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;->code:Ljava/lang/String;

    invoke-virtual {v0, p1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p1

    if-eqz p1, :cond_af

    goto :goto_b4

    :cond_af
    const/4 p1, 0x3

    invoke-static {p0, p1}, Lio/mesalabs/unica/settings/keybox/KeyboxUtils;->showToast(Landroid/content/Context;I)V

    goto :goto_b8

    :cond_b4
    :goto_b4
    const/4 p1, 0x2

    invoke-static {p0, p1}, Lio/mesalabs/unica/settings/keybox/KeyboxUtils;->showToast(Landroid/content/Context;I)V

    :goto_b8
    nop

    :goto_b9
    return-void
.end method

.method public static setKeyboxPrefSummary(Landroid/content/Context;Landroidx/preference/Preference;)V
    .locals 2

    invoke-static {}, Lcom/android/settingslib/utils/ThreadUtils;->getUiThreadHandler()Landroid/os/Handler;

    move-result-object v0

    new-instance v1, Lio/mesalabs/unica/settings/keybox/KeyboxUtils$$ExternalSyntheticLambda0;

    invoke-direct {v1, p0, v0, p1}, Lio/mesalabs/unica/settings/keybox/KeyboxUtils$$ExternalSyntheticLambda0;-><init>(Landroid/content/Context;Landroid/os/Handler;Landroidx/preference/Preference;)V

    invoke-static {v1}, Lcom/android/settingslib/utils/ThreadUtils;->postOnBackgroundThread(Ljava/lang/Runnable;)Lcom/google/common/util/concurrent/ListenableFuture;

    return-void
.end method

.method private static showToast(Landroid/content/Context;I)V
    .locals 1

    packed-switch p1, :pswitch_data_22

    return-void

    :pswitch_4
    nop

    const-string p1, "unica_keybox_toast_not_valid"

    goto :goto_13

    :pswitch_8
    nop

    const-string p1, "unica_keybox_toast_error_xml"

    goto :goto_13

    :pswitch_c
    nop

    const-string p1, "unica_keybox_toast_error"

    goto :goto_13

    :pswitch_10
    nop

    const-string p1, "unica_keybox_toast_loaded"

    :goto_13
    const-string v0, "string"

    invoke-static {v0, p1}, Lio/mesalabs/unica/utils/Utils;->getResourceId(Ljava/lang/String;Ljava/lang/String;)I

    move-result p1

    const/4 v0, 0x0

    invoke-static {p0, p1, v0}, Landroid/widget/Toast;->makeText(Landroid/content/Context;II)Landroid/widget/Toast;

    move-result-object p0

    invoke-virtual {p0}, Landroid/widget/Toast;->show()V

    return-void

    :pswitch_data_22
    .packed-switch 0x0
        :pswitch_10
        :pswitch_c
        :pswitch_8
        :pswitch_4
    .end packed-switch
.end method

.method private static verifyKeybox(Landroid/content/Context;)I
    .locals 10

    invoke-virtual {p0}, Landroid/content/Context;->getContentResolver()Landroid/content/ContentResolver;

    move-result-object p0

    const-string v0, "unica_keybox_data"

    invoke-static {p0, v0}, Landroid/provider/Settings$Secure;->getString(Landroid/content/ContentResolver;Ljava/lang/String;)Ljava/lang/String;

    move-result-object p0

    const/4 v0, -0x1

    if-eqz p0, :cond_15e

    invoke-virtual {p0}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object v1

    invoke-virtual {v1}, Ljava/lang/String;->isEmpty()Z

    move-result v1

    if-eqz v1, :cond_19

    goto/16 :goto_15e

    :cond_19
    sget-object v1, Ljava/util/Locale;->ROOT:Ljava/util/Locale;

    invoke-virtual {p0, v1}, Ljava/lang/String;->toUpperCase(Ljava/util/Locale;)Ljava/lang/String;

    move-result-object v1

    const-string v2, "<!DOCTYPE"

    invoke-virtual {v1, v2}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v2

    if-nez v2, :cond_15d

    const-string v2, "<!ENTITY"

    invoke-virtual {v1, v2}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v1

    if-eqz v1, :cond_31

    goto/16 :goto_15d

    :cond_31
    new-instance v1, Ljava/util/ArrayList;

    invoke-direct {v1}, Ljava/util/ArrayList;-><init>()V

    :try_start_36
    invoke-static {}, Lorg/xmlpull/v1/XmlPullParserFactory;->newInstance()Lorg/xmlpull/v1/XmlPullParserFactory;

    move-result-object v2

    invoke-virtual {v2}, Lorg/xmlpull/v1/XmlPullParserFactory;->newPullParser()Lorg/xmlpull/v1/XmlPullParser;

    move-result-object v2

    new-instance v3, Ljava/io/StringReader;

    invoke-direct {v3, p0}, Ljava/io/StringReader;-><init>(Ljava/lang/String;)V

    invoke-interface {v2, v3}, Lorg/xmlpull/v1/XmlPullParser;->setInput(Ljava/io/Reader;)V

    invoke-interface {v2}, Lorg/xmlpull/v1/XmlPullParser;->getEventType()I

    move-result p0

    :goto_4a
    const/4 v3, 0x1

    const/4 v4, 0x2

    if-eq p0, v3, :cond_78

    if-ne p0, v4, :cond_73

    const-string p0, "Certificate"

    invoke-interface {v2}, Lorg/xmlpull/v1/XmlPullParser;->getName()Ljava/lang/String;

    move-result-object v3

    invoke-virtual {p0, v3}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_73

    invoke-interface {v2}, Lorg/xmlpull/v1/XmlPullParser;->nextText()Ljava/lang/String;

    move-result-object p0

    if-eqz p0, :cond_73

    invoke-virtual {p0}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object v3

    invoke-virtual {v3}, Ljava/lang/String;->isEmpty()Z

    move-result v3

    if-nez v3, :cond_73

    invoke-virtual {p0}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object p0

    invoke-interface {v1, p0}, Ljava/util/List;->add(Ljava/lang/Object;)Z

    :cond_73
    invoke-interface {v2}, Lorg/xmlpull/v1/XmlPullParser;->next()I

    move-result p0
    :try_end_77
    .catch Ljava/lang/Exception; {:try_start_36 .. :try_end_77} :catch_15b

    goto :goto_4a

    :cond_78
    nop

    invoke-interface {v1}, Ljava/util/List;->isEmpty()Z

    move-result p0

    if-eqz p0, :cond_80

    return v0

    :cond_80
    new-instance p0, Ljava/util/ArrayList;

    invoke-interface {v1}, Ljava/util/List;->size()I

    move-result v2

    invoke-direct {p0, v2}, Ljava/util/ArrayList;-><init>(I)V

    nop

    :try_start_8a
    invoke-interface {v1}, Ljava/util/List;->iterator()Ljava/util/Iterator;

    move-result-object v1

    const/4 v2, 0x0

    move v5, v2

    :goto_90
    invoke-interface {v1}, Ljava/util/Iterator;->hasNext()Z

    move-result v6

    if-eqz v6, :cond_aa

    invoke-interface {v1}, Ljava/util/Iterator;->next()Ljava/lang/Object;

    move-result-object v6

    check-cast v6, Ljava/lang/String;

    invoke-static {v6}, Lio/mesalabs/unica/settings/keybox/KeyboxUtils;->parseCertificate(Ljava/lang/String;)Ljava/security/cert/X509Certificate;

    move-result-object v6

    invoke-interface {p0, v6}, Ljava/util/List;->add(Ljava/lang/Object;)Z
    :try_end_a3
    .catch Ljava/lang/Exception; {:try_start_8a .. :try_end_a3} :catch_159

    :try_start_a3
    invoke-virtual {v6}, Ljava/security/cert/X509Certificate;->checkValidity()V
    :try_end_a6
    .catch Ljava/security/cert/CertificateExpiredException; {:try_start_a3 .. :try_end_a6} :catch_a7
    .catch Ljava/security/cert/CertificateNotYetValidException; {:try_start_a3 .. :try_end_a6} :catch_a7
    .catch Ljava/lang/Exception; {:try_start_a3 .. :try_end_a6} :catch_159

    goto :goto_a9

    :catch_a7
    move-exception v5

    move v5, v3

    :goto_a9
    goto :goto_90

    :cond_aa
    nop

    :try_start_ab
    new-instance v1, Ljava/net/URL;

    const-string v6, "https://android.googleapis.com/attestation/status"

    invoke-direct {v1, v6}, Ljava/net/URL;-><init>(Ljava/lang/String;)V

    invoke-virtual {v1}, Ljava/net/URL;->openConnection()Ljava/net/URLConnection;

    move-result-object v1

    check-cast v1, Ljava/net/HttpURLConnection;

    const-string v6, "GET"

    invoke-virtual {v1, v6}, Ljava/net/HttpURLConnection;->setRequestMethod(Ljava/lang/String;)V

    const/16 v6, 0xbb8

    invoke-virtual {v1, v6}, Ljava/net/HttpURLConnection;->setConnectTimeout(I)V

    invoke-virtual {v1, v6}, Ljava/net/HttpURLConnection;->setReadTimeout(I)V

    const-string v6, "User-Agent"

    const-string v7, "UN1CA Settings"

    invoke-virtual {v1, v6, v7}, Ljava/net/HttpURLConnection;->setRequestProperty(Ljava/lang/String;Ljava/lang/String;)V

    const-string v6, "Cache-Control"

    const-string v7, "no-cache, no-store, no-transform, max-age=0"

    invoke-virtual {v1, v6, v7}, Ljava/net/HttpURLConnection;->setRequestProperty(Ljava/lang/String;Ljava/lang/String;)V
    :try_end_d3
    .catch Ljava/lang/Exception; {:try_start_ab .. :try_end_d3} :catch_154

    :try_start_d3
    invoke-virtual {v1}, Ljava/net/HttpURLConnection;->getResponseCode()I

    move-result v6
    :try_end_d7
    .catchall {:try_start_d3 .. :try_end_d7} :catchall_14f

    const/16 v7, 0xc8

    if-eq v6, v7, :cond_e4

    if-eqz v5, :cond_df

    move p0, v4

    goto :goto_e0

    :cond_df
    move p0, v0

    :goto_e0
    :try_start_e0
    invoke-virtual {v1}, Ljava/net/HttpURLConnection;->disconnect()V
    :try_end_e3
    .catch Ljava/lang/Exception; {:try_start_e0 .. :try_end_e3} :catch_154

    return p0

    :cond_e4
    :try_start_e4
    invoke-virtual {v1}, Ljava/net/HttpURLConnection;->getInputStream()Ljava/io/InputStream;

    move-result-object v6
    :try_end_e8
    .catchall {:try_start_e4 .. :try_end_e8} :catchall_14f

    :try_start_e8
    new-instance v7, Ljava/lang/String;

    invoke-virtual {v6}, Ljava/io/InputStream;->readAllBytes()[B

    move-result-object v8

    sget-object v9, Ljava/nio/charset/StandardCharsets;->UTF_8:Ljava/nio/charset/Charset;

    invoke-direct {v7, v8, v9}, Ljava/lang/String;-><init>([BLjava/nio/charset/Charset;)V
    :try_end_f3
    .catchall {:try_start_e8 .. :try_end_f3} :catchall_143

    if-eqz v6, :cond_f8

    :try_start_f5
    invoke-virtual {v6}, Ljava/io/InputStream;->close()V
    :try_end_f8
    .catchall {:try_start_f5 .. :try_end_f8} :catchall_14f

    :cond_f8
    :try_start_f8
    invoke-virtual {v1}, Ljava/net/HttpURLConnection;->disconnect()V

    nop

    new-instance v1, Lorg/json/JSONObject;

    invoke-direct {v1, v7}, Lorg/json/JSONObject;-><init>(Ljava/lang/String;)V

    const-string v6, "entries"

    invoke-virtual {v1, v6}, Lorg/json/JSONObject;->getJSONObject(Ljava/lang/String;)Lorg/json/JSONObject;

    move-result-object v1

    invoke-interface {p0}, Ljava/util/List;->iterator()Ljava/util/Iterator;

    move-result-object p0

    :goto_10b
    invoke-interface {p0}, Ljava/util/Iterator;->hasNext()Z

    move-result v6

    if-eqz v6, :cond_13e

    invoke-interface {p0}, Ljava/util/Iterator;->next()Ljava/lang/Object;

    move-result-object v6

    check-cast v6, Ljava/security/cert/X509Certificate;

    invoke-virtual {v6}, Ljava/security/cert/X509Certificate;->getSerialNumber()Ljava/math/BigInteger;

    move-result-object v7

    const/16 v8, 0x10

    invoke-virtual {v7, v8}, Ljava/math/BigInteger;->toString(I)Ljava/lang/String;

    move-result-object v7

    sget-object v8, Ljava/util/Locale;->ROOT:Ljava/util/Locale;

    invoke-virtual {v7, v8}, Ljava/lang/String;->toLowerCase(Ljava/util/Locale;)Ljava/lang/String;

    move-result-object v7

    invoke-virtual {v6}, Ljava/security/cert/X509Certificate;->getSerialNumber()Ljava/math/BigInteger;

    move-result-object v6

    invoke-virtual {v6}, Ljava/math/BigInteger;->toString()Ljava/lang/String;

    move-result-object v6

    invoke-virtual {v1, v7}, Lorg/json/JSONObject;->optJSONObject(Ljava/lang/String;)Lorg/json/JSONObject;

    move-result-object v7

    if-nez v7, :cond_13d

    invoke-virtual {v1, v6}, Lorg/json/JSONObject;->optJSONObject(Ljava/lang/String;)Lorg/json/JSONObject;

    move-result-object v6
    :try_end_139
    .catch Ljava/lang/Exception; {:try_start_f8 .. :try_end_139} :catch_154

    if-eqz v6, :cond_13c

    goto :goto_13d

    :cond_13c
    goto :goto_10b

    :cond_13d
    :goto_13d
    return v3

    :cond_13e
    if-eqz v5, :cond_141

    goto :goto_142

    :cond_141
    move v4, v2

    :goto_142
    return v4

    :catchall_143
    move-exception p0

    if-eqz v6, :cond_14e

    :try_start_146
    invoke-virtual {v6}, Ljava/io/InputStream;->close()V
    :try_end_149
    .catchall {:try_start_146 .. :try_end_149} :catchall_14a

    goto :goto_14e

    :catchall_14a
    move-exception v2

    :try_start_14b
    invoke-virtual {p0, v2}, Ljava/lang/Throwable;->addSuppressed(Ljava/lang/Throwable;)V

    :cond_14e
    :goto_14e
    throw p0
    :try_end_14f
    .catchall {:try_start_14b .. :try_end_14f} :catchall_14f

    :catchall_14f
    move-exception p0

    :try_start_150
    invoke-virtual {v1}, Ljava/net/HttpURLConnection;->disconnect()V

    throw p0
    :try_end_154
    .catch Ljava/lang/Exception; {:try_start_150 .. :try_end_154} :catch_154

    :catch_154
    move-exception p0

    if-eqz v5, :cond_158

    move v0, v4

    :cond_158
    return v0

    :catch_159
    move-exception p0

    return v0

    :catch_15b
    move-exception p0

    return v0

    :cond_15d
    :goto_15d
    return v0

    :cond_15e
    :goto_15e
    return v0
.end method
