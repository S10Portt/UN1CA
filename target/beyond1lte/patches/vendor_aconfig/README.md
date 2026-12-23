# Vendor aconfig storage

S26 `aconfigd-system` loads storage files for system, system_ext, product and
vendor. The S10 target vendor tree has no `/vendor/etc/aconfig`, so early
platform init logs `skip vendor initialization due to missing storage files`
and exits with status 5; the post-fs platform init then exits with status 6.

Copy the donor `vendor/etc/aconfig` storage files and `aconfig_flags.pb` with
explicit S10 vendor metadata. The files are placeholders when the vendor
package defines no flags, but aconfigd still requires them to complete
initialization. The donor's vendor aconfig reader library is not copied because
the S10 vendor tree does not use it.
