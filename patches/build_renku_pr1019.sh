#!/usr/bin/env bash
set -Eeuo pipefail
umask 022

trap 'rc=$?; echo "BUILD_SCRIPT_FAILED exit=$rc line=$LINENO command=$BASH_COMMAND" >&2; exit "$rc"' ERR

: "${HAIKU_REVISION:?HAIKU_REVISION is required}"
: "${EXPECTED_SOURCE:?EXPECTED_SOURCE is required}"

SOURCE_DIR=/src/renku-source
OUTPUT_DIR=/src/out
CROSS_PREFIX=/tools/cross-tools-x86_64/bin/x86_64-unknown-haiku-
TARGET_CC="${CROSS_PREFIX}gcc"

# The checkout is mounted from the host runner and owned by its UID. The
# cross-toolchain container runs as root, so explicitly trust only these paths.
git config --global --add safe.directory /src
git config --global --add safe.directory /src/renku-source

echo "BUILD_SCRIPT_START"
echo "EXPECTED_SOURCE=${EXPECTED_SOURCE}"
echo "HAIKU_REVISION=${HAIKU_REVISION}"

cd "${SOURCE_DIR}"
actual_source="$(git rev-parse HEAD)"
echo "SOURCE_COMMIT=${actual_source}"
test "${actual_source}" = "${EXPECTED_SOURCE}"

echo "=== Verify pinned target toolchain ==="
test -x "${TARGET_CC}"
gcc_version="$("${TARGET_CC}" -dumpfullversion -dumpversion)"
gcc_machine="$("${TARGET_CC}" -dumpmachine)"
echo "TARGET_CC=${TARGET_CC}"
echo "GCC_VERSION=${gcc_version}"
echo "GCC_MACHINE=${gcc_machine}"
test "${gcc_version}" = "13.3.0"
test "${gcc_machine}" = "x86_64-unknown-haiku"
test -x /bin/package
command -v wget >/dev/null

cat > build/jam/UserBuildConfig <<EOF
HAIKU_REVISION = "${HAIKU_REVISION}" ;
# Focused driver builds need no file attributes on the driver or the
# kernel import targets linked by it. KernelLd otherwise invokes MimeSet,
# which pulls the unrelated full MIME database into this build graph.
DONT_USE_BEOS_RULES on i2c_hid linkhack.so kernel_x86_64 = true ;
SetConfigVar WARNINGS : HAIKU_TOP src system kernel : 1 : global ;
EOF
grep -F 'HAIKU_REVISION' build/jam/UserBuildConfig

rm -rf generated
mkdir -p generated
cd generated
echo "=== Configure cross-build ==="
../configure --cross-tools-prefix "${CROSS_PREFIX}" --distro-compatibility default

echo "=== Prepare exact GCC 13.3 syslibs ==="
package_name=gcc_syslibs_devel-13.3.0_2023_08_10-6-x86_64
mkdir -p download "build_packages/${package_name}"
wget --tries=5 --timeout=60 -O "download/${package_name}.hpkg" \
  "https://haiku-buildpackages.cdn.haiku-os.org/packages/${package_name}.hpkg"
/bin/package extract -C "build_packages/${package_name}" "download/${package_name}.hpkg"
test -s "build_packages/${package_name}/develop/lib/libsupc++.a"
touch "build_packages/${package_name}"

cd "${SOURCE_DIR}"
TOP="${SOURCE_DIR}"
mkdir -p "${OUTPUT_DIR}"
rm -f "${OUTPUT_DIR}/i2c_hid" "${OUTPUT_DIR}/BUILD_DRIVER_OK" "${OUTPUT_DIR}/JAM_PLAN.txt"

cd src/add-ons/kernel/drivers/input/i2c_hid
plan="${OUTPUT_DIR}/JAM_PLAN.txt"

echo "=== Jam dependency preflight ==="
if ! jam -n -sHAIKU_OUTPUT_DIR="${TOP}/generated" i2c_hid > "${plan}" 2>&1; then
  cat "${plan}"
  echo "ERROR: Jam dependency graph did not resolve."
  exit 1
fi

if grep -F -e "application.rsrc" -e "mime_db" "${plan}"; then
  echo "ERROR: MIME database entered the focused driver dependency graph."
  exit 1
fi
if grep -F "/boot/develop/lib/x86/kernel.so" "${plan}"; then
  echo "ERROR: preinstalled kernel ABI found in link graph."
  exit 1
fi
grep -F "kernel.so" "${plan}" >/dev/null || {
  echo "ERROR: pinned source kernel.so is not in the link graph."
  exit 1
}
grep -F "Slab.cpp" "${plan}" >/dev/null || {
  echo "ERROR: expected pinned kernel dependency was not resolved."
  exit 1
}
grep -F "TouchpadProtocolHandler.cpp" "${plan}" >/dev/null || {
  echo "ERROR: Precision Touchpad handler missing from Jam graph."
  exit 1
}
echo "JAM_PREFLIGHT_PASS"
grep -F -e "kernel.so" -e "Slab.cpp" -e "TouchpadProtocolHandler" "${plan}" | tail -n 25

echo "=== Build i2c_hid and kernel.so from the pinned target source ==="
NCPU="$(nproc)"
if [ "${NCPU}" -gt 8 ]; then NCPU=8; fi
jam -q -j"${NCPU}" -sHAIKU_OUTPUT_DIR="${TOP}/generated" i2c_hid

addon="$(find "${TOP}/generated" -type f -path '*/add-ons/kernel/drivers/input/i2c_hid/i2c_hid' | head -n 1)"
if [ -z "${addon}" ] || [ ! -s "${addon}" ]; then
  echo "ERROR: built i2c_hid output not found."
  find "${TOP}/generated" -type f | grep -F "i2c_hid" || true
  exit 1
fi

install -m 0755 "${addon}" "${OUTPUT_DIR}/i2c_hid"
test -s "${OUTPUT_DIR}/i2c_hid"
file "${OUTPUT_DIR}/i2c_hid"
sha="$(sha256sum "${OUTPUT_DIR}/i2c_hid" | awk '{print $1}')"
printf 'BUILD_DRIVER_PASS revision=%s sha256=%s\n' "${HAIKU_REVISION}" "${sha}" > "${OUTPUT_DIR}/BUILD_DRIVER_OK"
echo "BUILD_DRIVER_PASS revision=${HAIKU_REVISION} sha256=${sha}"
echo "BUILD_SCRIPT_END"
