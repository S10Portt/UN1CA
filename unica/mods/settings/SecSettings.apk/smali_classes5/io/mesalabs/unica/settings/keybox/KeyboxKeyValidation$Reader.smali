.class final Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;
.super Ljava/lang/Object;
.source "KeyboxKeyValidation.java"


# annotations
.annotation system Ldalvik/annotation/EnclosingClass;
    value = Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation;
.end annotation

.annotation system Ldalvik/annotation/InnerClass;
    accessFlags = 0x1a
    name = "Reader"
.end annotation


# instance fields
.field final data:[B

.field pos:I


# direct methods
.method constructor <init>([B)V
    .locals 0

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    iput-object p1, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->data:[B

    return-void
.end method


# virtual methods
.method end()V
    .locals 2
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Ljava/security/GeneralSecurityException;
        }
    .end annotation

    iget v0, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->pos:I

    iget-object v1, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->data:[B

    array-length v1, v1

    if-ne v0, v1, :cond_8

    return-void

    :cond_8
    new-instance v0, Ljava/security/GeneralSecurityException;

    invoke-direct {v0}, Ljava/security/GeneralSecurityException;-><init>()V

    throw v0
.end method

.method has(I)Z
    .locals 2

    iget v0, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->pos:I

    iget-object v1, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->data:[B

    array-length v1, v1

    if-ge v0, v1, :cond_13

    iget-object v0, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->data:[B

    iget v1, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->pos:I

    aget-byte v0, v0, v1

    and-int/lit16 v0, v0, 0xff

    if-ne v0, p1, :cond_13

    const/4 p1, 0x1

    goto :goto_14

    :cond_13
    const/4 p1, 0x0

    :goto_14
    return p1
.end method

.method integer()Ljava/math/BigInteger;
    .locals 3
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Ljava/security/GeneralSecurityException;
        }
    .end annotation

    const/4 v0, 0x2

    invoke-virtual {p0, v0}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->read(I)[B

    move-result-object v0

    array-length v1, v0

    if-eqz v1, :cond_29

    array-length v1, v0

    const/4 v2, 0x1

    if-le v1, v2, :cond_17

    const/4 v1, 0x0

    aget-byte v1, v0, v1

    if-nez v1, :cond_17

    aget-byte v1, v0, v2

    and-int/lit16 v1, v1, 0x80

    if-eqz v1, :cond_29

    :cond_17
    new-instance v1, Ljava/math/BigInteger;

    invoke-direct {v1, v0}, Ljava/math/BigInteger;-><init>([B)V

    invoke-virtual {v1}, Ljava/math/BigInteger;->signum()I

    move-result v0

    if-ltz v0, :cond_23

    return-object v1

    :cond_23
    new-instance v0, Ljava/security/GeneralSecurityException;

    invoke-direct {v0}, Ljava/security/GeneralSecurityException;-><init>()V

    throw v0

    :cond_29
    new-instance v0, Ljava/security/GeneralSecurityException;

    invoke-direct {v0}, Ljava/security/GeneralSecurityException;-><init>()V

    throw v0
.end method

.method read(I)[B
    .locals 6
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Ljava/security/GeneralSecurityException;
        }
    .end annotation

    invoke-virtual {p0, p1}, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->has(I)Z

    move-result p1

    if-eqz p1, :cond_86

    iget p1, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->pos:I

    add-int/lit8 p1, p1, 0x1

    iput p1, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->pos:I

    iget p1, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->pos:I

    iget-object v0, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->data:[B

    array-length v0, v0

    if-eq p1, v0, :cond_80

    iget-object p1, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->data:[B

    iget v0, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->pos:I

    add-int/lit8 v1, v0, 0x1

    iput v1, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->pos:I

    aget-byte p1, p1, v0

    and-int/lit16 p1, p1, 0xff

    const/16 v0, 0x80

    if-lt p1, v0, :cond_61

    and-int/lit8 p1, p1, 0x7f

    if-eqz p1, :cond_5b

    const/4 v1, 0x3

    if-gt p1, v1, :cond_5b

    iget-object v1, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->data:[B

    array-length v1, v1

    iget v2, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->pos:I

    sub-int/2addr v1, v2

    if-gt p1, v1, :cond_5b

    iget-object v1, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->data:[B

    iget v2, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->pos:I

    aget-byte v1, v1, v2

    if-eqz v1, :cond_5b

    nop

    const/4 v1, 0x0

    move v2, v1

    :goto_3d
    if-ge v2, p1, :cond_51

    shl-int/lit8 v1, v1, 0x8

    iget-object v3, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->data:[B

    iget v4, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->pos:I

    add-int/lit8 v5, v4, 0x1

    iput v5, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->pos:I

    aget-byte v3, v3, v4

    and-int/lit16 v3, v3, 0xff

    or-int/2addr v1, v3

    add-int/lit8 v2, v2, 0x1

    goto :goto_3d

    :cond_51
    if-lt v1, v0, :cond_55

    move p1, v1

    goto :goto_61

    :cond_55
    new-instance p1, Ljava/security/GeneralSecurityException;

    invoke-direct {p1}, Ljava/security/GeneralSecurityException;-><init>()V

    throw p1

    :cond_5b
    new-instance p1, Ljava/security/GeneralSecurityException;

    invoke-direct {p1}, Ljava/security/GeneralSecurityException;-><init>()V

    throw p1

    :cond_61
    :goto_61
    iget-object v0, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->data:[B

    array-length v0, v0

    iget v1, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->pos:I

    sub-int/2addr v0, v1

    if-gt p1, v0, :cond_7a

    iget-object v0, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->data:[B

    iget v1, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->pos:I

    iget v2, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->pos:I

    add-int/2addr v2, p1

    invoke-static {v0, v1, v2}, Ljava/util/Arrays;->copyOfRange([BII)[B

    move-result-object v0

    iget v1, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->pos:I

    add-int/2addr v1, p1

    iput v1, p0, Lio/mesalabs/unica/settings/keybox/KeyboxKeyValidation$Reader;->pos:I

    return-object v0

    :cond_7a
    new-instance p1, Ljava/security/GeneralSecurityException;

    invoke-direct {p1}, Ljava/security/GeneralSecurityException;-><init>()V

    throw p1

    :cond_80
    new-instance p1, Ljava/security/GeneralSecurityException;

    invoke-direct {p1}, Ljava/security/GeneralSecurityException;-><init>()V

    throw p1

    :cond_86
    new-instance p1, Ljava/security/GeneralSecurityException;

    invoke-direct {p1}, Ljava/security/GeneralSecurityException;-><init>()V

    throw p1
.end method
