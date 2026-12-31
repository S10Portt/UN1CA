# The eSE of the S10 can not be opened by the One UI 9 SKMSAgent. Its boot check still turns NFC on for it
# and does not turn it off again when the check fails.
SMALI_PATCH "system" "system/priv-app/SKMSAgent/SKMSAgent.apk" \
    "smali/com/skms/android/agent/eSEStateCheckReceiver.smali" "null" \
    'onReceive(Landroid/content/Context;Landroid/content/Intent;)V' || return 1
