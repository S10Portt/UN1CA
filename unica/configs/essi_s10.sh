# SPDX-License-Identifier: GPL-3.0-or-later
# Keep shared S942N product-feature values; use registered offline donors
# (SM-S942N/KOO for One UI 9.0 / SDK 37 system, SM-S901B/EUX for native ARM32).
source "$SRC_DIR/unica/configs/essi.sh" || return 1
SOURCE_FIRMWARE="SM-S942N/KOO"
SOURCE_FIRMWARE_OFFLINE=true
SOURCE_EXTRA_FIRMWARES=("SM-S901B/EUX")
