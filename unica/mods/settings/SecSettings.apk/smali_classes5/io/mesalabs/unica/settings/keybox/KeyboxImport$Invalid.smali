.class public final Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;
.super Ljava/lang/Exception;
.source "KeyboxImport.java"


# annotations
.annotation system Ldalvik/annotation/EnclosingClass;
    value = Lio/mesalabs/unica/settings/keybox/KeyboxImport;
.end annotation

.annotation system Ldalvik/annotation/InnerClass;
    accessFlags = 0x19
    name = "Invalid"
.end annotation


# instance fields
.field public final code:Ljava/lang/String;


# direct methods
.method constructor <init>(Ljava/lang/String;Ljava/lang/String;)V
    .locals 0

    invoke-direct {p0, p2}, Ljava/lang/Exception;-><init>(Ljava/lang/String;)V

    iput-object p1, p0, Lio/mesalabs/unica/settings/keybox/KeyboxImport$Invalid;->code:Ljava/lang/String;

    return-void
.end method
