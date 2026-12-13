# RenkuOS PR #1019 build note

Target: CHUWI MiniBook X N150 RenkuOS x86_64, kernel revision `hrev60072+631`.

Pinned source:
- RenkuOS base tree: `d8089a1293011471dcc71f2b8b0d03f430ecf339`
- Kernel tree used to produce the driver's link ABI: the same pinned source tree above
- Precision Touchpad handler: upstream PR #1019 commit `869c70abfbb050a252b883e6cd5f13521e6b9640`

## Build invariants

- The build VM is Haiku R1/beta6 only as a build host. Its installed `kernel.so` must never be used for this target.
- `PLATFORM` remains `haiku`. The Jam `KernelAddon` rule therefore links against `kernel.so` generated from the pinned `hrev60072+631` source tree, keeping the driver and kernel ABI aligned.
- The `i2c_hid` target has `DONT_USE_BEOS_RULES` enabled, avoiding unrelated MIME metadata work such as `application.rsrc`.
- One existing GCC 13 `format-overflow` diagnostic is downgraded only for `src/system/kernel/slab/Slab.cpp`. The warning remains visible; kernel source is not patched, and warnings-as-errors remain enabled for the input-driver sources.
- Before compilation, CI runs `jam -n` against the exact target and rejects an unresolved dependency graph, any MIME database dependency, any build-host `kernel.so` reference, or a missing Precision Touchpad handler.

The CI packages the x86_64 `i2c_hid` add-on with guarded install and restore scripts. The installer targets the non-packaged add-on overlay and refuses a running kernel revision mismatch.
