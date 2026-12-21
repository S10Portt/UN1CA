.class public final Lio/mesalabs/unica/settings/pif/PixelProfiles;
.super Ljava/lang/Object;
.source "PixelProfiles.java"


# direct methods
.method private constructor <init>()V
    .locals 0

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    return-void
.end method

.method public static initialSdk(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;
    .locals 1

    if-nez p0, :cond_3

    return-object p1

    :cond_3
    invoke-virtual {p0}, Ljava/lang/String;->hashCode()I

    move-result v0

    sparse-switch v0, :sswitch_data_140

    :cond_a
    goto/16 :goto_126

    :sswitch_c
    const-string v0, "mustang"

    invoke-virtual {p0, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_a

    const/16 p0, 0x12

    goto/16 :goto_127

    :sswitch_18
    const-string v0, "stallion"

    invoke-virtual {p0, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_a

    const/16 p0, 0x14

    goto/16 :goto_127

    :sswitch_24
    const-string v0, "cheetah"

    invoke-virtual {p0, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_a

    const/4 p0, 0x4

    goto/16 :goto_127

    :sswitch_2f
    const-string v0, "grizzly"

    invoke-virtual {p0, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_a

    const/16 p0, 0x16

    goto/16 :goto_127

    :sswitch_3b
    const-string v0, "tokay"

    invoke-virtual {p0, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_a

    const/16 p0, 0xb

    goto/16 :goto_127

    :sswitch_47
    const-string v0, "shiba"

    invoke-virtual {p0, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_a

    const/16 p0, 0x8

    goto/16 :goto_127

    :sswitch_53
    const-string v0, "raven"

    invoke-virtual {p0, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_a

    const/4 p0, 0x1

    goto/16 :goto_127

    :sswitch_5e
    const-string v0, "rango"

    invoke-virtual {p0, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_a

    const/16 p0, 0x13

    goto/16 :goto_127

    :sswitch_6a
    const-string v0, "husky"

    invoke-virtual {p0, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_a

    const/16 p0, 0x9

    goto/16 :goto_127

    :sswitch_76
    const-string v0, "felix"

    invoke-virtual {p0, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_a

    const/4 p0, 0x6

    goto/16 :goto_127

    :sswitch_81
    const-string v0, "comet"

    invoke-virtual {p0, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_a

    const/16 p0, 0xe

    goto/16 :goto_127

    :sswitch_8d
    const-string v0, "akita"

    invoke-virtual {p0, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_a

    const/16 p0, 0xa

    goto/16 :goto_127

    :sswitch_99
    const-string v0, "yogi"

    invoke-virtual {p0, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_a

    const/16 p0, 0x18

    goto/16 :goto_127

    :sswitch_a5
    const-string v0, "tegu"

    invoke-virtual {p0, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_a

    const/16 p0, 0xf

    goto/16 :goto_127

    :sswitch_b1
    const-string v0, "lynx"

    invoke-virtual {p0, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_a

    const/4 p0, 0x5

    goto/16 :goto_127

    :sswitch_bc
    const-string v0, "cubs"

    invoke-virtual {p0, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_a

    const/16 p0, 0x15

    goto :goto_127

    :sswitch_c7
    const-string v0, "bluejay"

    invoke-virtual {p0, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_a

    const/4 p0, 0x2

    goto :goto_127

    :sswitch_d1
    const-string v0, "tangorpro"

    invoke-virtual {p0, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_a

    const/4 p0, 0x7

    goto :goto_127

    :sswitch_db
    const-string v0, "frankel"

    invoke-virtual {p0, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_a

    const/16 p0, 0x10

    goto :goto_127

    :sswitch_e6
    const-string v0, "panther"

    invoke-virtual {p0, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_a

    const/4 p0, 0x3

    goto :goto_127

    :sswitch_f0
    const-string v0, "oriole"

    invoke-virtual {p0, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_a

    const/4 p0, 0x0

    goto :goto_127

    :sswitch_fa
    const-string v0, "komodo"

    invoke-virtual {p0, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_a

    const/16 p0, 0xd

    goto :goto_127

    :sswitch_105
    const-string v0, "kodiak"

    invoke-virtual {p0, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_a

    const/16 p0, 0x17

    goto :goto_127

    :sswitch_110
    const-string v0, "caiman"

    invoke-virtual {p0, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_a

    const/16 p0, 0xc

    goto :goto_127

    :sswitch_11b
    const-string v0, "blazer"

    invoke-virtual {p0, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result p0

    if-eqz p0, :cond_a

    const/16 p0, 0x11

    goto :goto_127

    :goto_126
    const/4 p0, -0x1

    :goto_127
    packed-switch p0, :pswitch_data_1a6

    return-object p1

    :pswitch_12b
    const-string p0, "37"

    return-object p0

    :pswitch_12e
    const-string p0, "36"

    return-object p0

    :pswitch_131
    const-string p0, "35"

    return-object p0

    :pswitch_134
    const-string p0, "34"

    return-object p0

    :pswitch_137
    const-string p0, "33"

    return-object p0

    :pswitch_13a
    const-string p0, "32"

    return-object p0

    :pswitch_13d
    const-string p0, "31"

    return-object p0

    :sswitch_data_140
    .sparse-switch
        -0x52a53a10 -> :sswitch_11b
        -0x5187f251 -> :sswitch_110
        -0x431e392d -> :sswitch_105
        -0x431a0aef -> :sswitch_fa
        -0x3c1e327e -> :sswitch_f0
        -0x2f7b97c2 -> :sswitch_e6
        -0x24316647 -> :sswitch_db
        -0x3a95f3c -> :sswitch_d1
        -0xf1ac78 -> :sswitch_c7
        0x2ec443 -> :sswitch_bc
        0x32ec17 -> :sswitch_b1
        0x36431f -> :sswitch_a5
        0x38ae78 -> :sswitch_99
        0x589242c -> :sswitch_8d
        0x5a731f0 -> :sswitch_81
        0x5cce97c -> :sswitch_76
        0x5f078f4 -> :sswitch_6a
        0x6743947 -> :sswitch_5e
        0x6745710 -> :sswitch_53
        0x6856bf3 -> :sswitch_47
        0x696b988 -> :sswitch_3b
        0x112b3eab -> :sswitch_2f
        0x2c3fd9b6 -> :sswitch_24
        0x4e24b068 -> :sswitch_18
        0x5438ff31 -> :sswitch_c
    .end sparse-switch

    :pswitch_data_1a6
    .packed-switch 0x0
        :pswitch_13d
        :pswitch_13d
        :pswitch_13a
        :pswitch_137
        :pswitch_137
        :pswitch_137
        :pswitch_137
        :pswitch_137
        :pswitch_134
        :pswitch_134
        :pswitch_134
        :pswitch_134
        :pswitch_134
        :pswitch_134
        :pswitch_134
        :pswitch_131
        :pswitch_12e
        :pswitch_12e
        :pswitch_12e
        :pswitch_12e
        :pswitch_12e
        :pswitch_12b
        :pswitch_12b
        :pswitch_12b
        :pswitch_12b
    .end packed-switch
.end method
