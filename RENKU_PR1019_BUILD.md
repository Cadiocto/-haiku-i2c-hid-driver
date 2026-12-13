# RenkuOS Precision Touchpad PR #1019 backport build

This isolated branch targets the CHUWI MiniBook X installation reported as `hrev60072+631`.

- RenkuOS base source: `d8089a1293011471dcc71f2b8b0d03f430ecf339`
- Upstream Precision Touchpad handler: RenkuOS PR #1019, `869c70abfbb050a252b883e6cd5f13521e6b9640`
- Architecture: x86_64
- Built component: `i2c_hid` only
- The source revision is fixed through `build/jam/UserBuildConfig`.
- Install method: non-packaged driver override, leaving the packaged system driver intact.
- Rollback: run `restore.sh` as root and reboot.

The installer must refuse to install when the running kernel revision does not match the build target.
