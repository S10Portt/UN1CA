# SPDX-License-Identifier: GPL-3.0-or-later
# Keep vendor/odm/etc/build.prop ABI list aligned with arm64-only system/product/vendor.
ODM_PROP="$WORK_DIR/vendor/odm/etc/build.prop"
if [ -f "$ODM_PROP" ]; then
    LOG "- Aligning odm ABI props to arm64-v8a in /vendor/odm/etc/build.prop"
    sed -i \
        -e 's/^ro\.odm\.product\.cpu\.abilist=.*/ro.odm.product.cpu.abilist=arm64-v8a/' \
        -e 's/^ro\.odm\.product\.cpu\.abilist32=.*/ro.odm.product.cpu.abilist32=/' \
        -e 's/^ro\.odm\.product\.cpu\.abilist64=.*/ro.odm.product.cpu.abilist64=arm64-v8a/' \
        "$ODM_PROP" || return 1
fi
unset ODM_PROP
