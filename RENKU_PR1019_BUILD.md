# Build note

The isolated RenkuOS PR #1019 build targets the laptop's reported source revision:
- Source commit: `d8089a1293011471dcc71f2b8b0d03f430ecf339`
- Kernel revision: `hrev60072+631`
- Driver: x86_64 `i2c_hid`

Builds are run from the driver's own Jamfile directory with an explicit
`HAIKU_OUTPUT_DIR`, so unrelated application/resource targets are not part
of the driver build. The Jam revision override is defined in
`build/jam/UserBuildConfig`.

Installation is provided as a non-packaged add-on override and has a rollback
script. The installer refuses a kernel revision mismatch.
