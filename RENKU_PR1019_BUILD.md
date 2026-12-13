# RenkuOS PR #1019 build note

Target: CHUWI MiniBook X N150 RenkuOS x86_64, reported kernel revision `hrev60072+631`.

Pinned source:
- RenkuOS base tree: `d8089a1293011471dcc71f2b8b0d03f430ecf339`
- Precision Touchpad handler: upstream PR #1019 commit `869c70abfbb050a252b883e6cd5f13521e6b9640`

The CI invokes the explicit `i2c_hid` Jam target from its own Jamfile directory. It must not invoke Jam's default target set: the latter includes unrelated application resources such as `application.rsrc`.

On successful build, CI packages the x86_64 `i2c_hid` addon with a guarded install and restore script.
The installer targets the non-packaged add-on overlay and refuses a running kernel revision mismatch.
