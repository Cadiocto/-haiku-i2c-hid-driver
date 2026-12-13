# RenkuOS PR #1019 build note

Target: CHUWI MiniBook X N150 RenkuOS x86_64, kernel revision `hrev60072+631`.

Pinned source:
- RenkuOS base tree: `d8089a1293011471dcc71f2b8b0d03f430ecf339`
- Kernel tree used to produce the driver's link ABI: the same pinned source tree above
- Precision Touchpad handler: upstream PR #1019 commit `869c70abfbb050a252b883e6cd5f13521e6b9640`

## Build environment

The workflow uses the official RenkuOS cross-toolchain:
- Image: `ghcr.io/renkuos/cross-compiler@sha256:4c3b2535cac7eb9e0b436e1386268728ca37e72b293b8f75c11927cc1dd1487f`
- Toolchain source pin: buildtools `33d46bf5c300bd34cd07c596431e4545c754ac03`
- Target compiler: `x86_64-unknown-haiku-gcc 13.3.0`
- GCC syslibs package: `gcc_syslibs_devel-13.3.0_2023_08_10-6-x86_64`

The build is implemented in the checked-in script `patches/build_renku_pr1019.sh`. GitHub Actions invokes that file directly inside Docker, avoiding a nested shell heredoc. The script emits explicit start, toolchain, Jam-preflight, build-pass, and SHA-256 markers.

## Build invariants

- `HAIKU_REVISION` is set to `hrev60072+631`.
- `PLATFORM` remains `haiku`; `kernel.so` is built from the exact pinned source tree. No kernel library from the build VM is used.
- `DONT_USE_BEOS_RULES` is enabled on `i2c_hid` and the two exact `KernelLd` helpers used by this target (`linkhack.so` and `kernel_x86_64`). Their source Jamfile rules otherwise invoke `MimeSet` and pull in the unrelated MIME database. No source or ABI code is changed.
- The pinned 2026-11 kernel predates the GCC 13.3 toolchain. Kernel-subtree warnings remain visible but are non-fatal; input-driver sources, including `TouchpadProtocolHandler.cpp`, retain warnings-as-errors.
- The Jam dry-run rejects a MIME DB dependency, preinstalled kernel ABI, missing source `kernel.so`, missing `Slab.cpp`, or missing Precision Touchpad handler.
- The host job independently verifies the build marker, non-empty output, ELF64 x86_64 header, and SHA-256 before packaging.
- The ZIP is created and CRC-checked with Python's standard-library `zipfile`, without external zip/unzip dependencies.

The installer targets the non-packaged add-on overlay and refuses a running kernel revision mismatch. It never overwrites the packaged system driver.
