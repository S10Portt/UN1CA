# Native display boot properties

One UI 9 `WindowManagerService.applyForcedPropertiesForDefaultDisplay()` falls
back to 75% of the initial display size and density when both
`display_size_forced` and `ro.config.size_override` are empty. On the S10 this
forced 1080x2280 / 315 dpi while bootanimation had already started at
1440x3040, cropping the logo into the lower-right corner.

S26 SurfaceFlinger reads `ro.sf.lcd_density` instead of the S10-only
`ro.sf.init.lcd_density`. Replace the legacy vendor `ro.sf.lcd_density=420`
with `560`, and set `ro.config.size_override=1440,3040` on system so WMS skips
the 75% fallback. Keep `ro.sf.init.lcd_density=560` intact.

Flash only after formatting `/data` (or clearing the stored
`display_size_forced` / `display_density_forced` settings); existing userdata
would reapply the stale FHD / 315 dpi values. The first boot may take several
minutes for dex optimization. Selecting another resolution in Settings later
can restore saved forced values, so bootanimation/projection handling for
post-boot resolution changes remains a separate follow-up.
