# RenkuOS PR #1019 build note

Target: CHUWI MiniBook X N150 RenkuOS x86_64, kernel revision `hrev60072+631`.

Pinned source:
- RenkuOS base tree: `d8089a1293011471dcc71f2b8b0d03f430ecf339`
- Kernel tree used to produce the driver's link ABI: the same pinned source tree above
- Precision Touchpad handler: upstream PR #1019 commit `869c70abfbb050a252b883e6cd5f13521e6b9640`

## Build environment

The workflow uses the same cross-toolchain mechanism as the official RenkuOS image build:
- Image: `ghcr.io/renkuos/cross-compiler@sha256:4c3b2535cac7eb9e0b436e1386268728ca37e72b293b8f75c11927cc1dd1487f`
- Toolchain source pin: buildtools `33d46bf5c300bd34cd07c596431e4545c754ac03`
- Target compiler: `x86_64-unknown-haiku-gcc 13.3.0`
- GCC syslibs package: `gcc_syslibs_devel-13.3.0_2023_08_10-6-x86_64`

The previous Haiku R1/beta6 VM route was incorrect for this build: it exposed a host GCC 15.3.0 and did not provide the pinned target toolchain. The build now uses the official cross-toolchain image and verifies the target compiler version and target triple before running Jam.

## Build invariants

- `HAIKU_REVISION` is set to `hrev60072+631`.
- `PLATFORM` remains `haiku`. `KernelAddon` therefore links against `kernel.so` built from the exact pinned source tree. No installed kernel library from the build VM is used.
- `DONT_USE_BEOS_RULES` is enabled only on the `i2c_hid` target, avoiding unrelated MIME metadata work such as `application.rsrc`.
- The pinned 2026-11 kernel predates the GCC 13.3 build toolchain. Kernel-subtree warnings remain visible but are non-fatal; the input-driver subtree, including `TouchpadProtocolHandler.cpp`, remains warnings-as-errors.
- Before compilation, CI runs `jam -n` against the exact target and rejects an unresolved dependency graph, any MIME database dependency, any build-host kernel library reference, a missing source-built `kernel.so`, or a missing Precision Touchpad handler.

The CI packages the x86_64 `i2c_hid` add-on with guarded install and restore scripts. The installer targets the non-packaged add-on overlay and refuses a running kernel revision mismatch.
