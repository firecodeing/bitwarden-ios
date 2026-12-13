#!/usr/bin/env bash
#
# Prepares a local BitwardenSdk package with a macOS FFI slice so the BitwardenMac target can be
# built and tested without publishing a new SDK release.
#
# Run on a macOS machine with the Rust toolchain (rustup) and the GitHub CLI installed.
#
# Usage:
#
#   $ ./Scripts/setup-macos-ffi.sh
#
# Environment:
#   SDK_INTERNAL_REF: The sdk-internal commit to build the FFI from.
#                     Defaults to 3bc960095e35f0adfcfe4d24079a9cebe1b10481.
#
# The script:
#   1. Clones (or updates) the SDK fork's macos-support branch into ../bitwarden-sdk-swift.
#   2. Builds a BitwardenFFI.xcframework containing macOS slices with the fork's
#      Scripts/build-macos-ffi.sh.
#   3. Repoints the fork's Package.swift BitwardenFFI binary target at the local xcframework.
#
# After running this script, regenerate the Xcode projects with the local SDK enabled and build
# the macOS app:
#
#   $ LOCAL_SDK_SWIFT=true ./Scripts/bootstrap.sh
#   $ ./Scripts/build.sh project-pm.yml BitwardenMac Mac

set -euo pipefail

REPO_ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." &> /dev/null && pwd)
SDK_DIR="${REPO_ROOT}/../bitwarden-sdk-swift"
SDK_BRANCH="macos-support-4.0.0-10167"
SDK_INTERNAL_REF="${SDK_INTERNAL_REF:-3bc960095e35f0adfcfe4d24079a9cebe1b10481}"
OUTPUT_DIR="${REPO_ROOT}/build/macos-ffi"

mkdir -p "${OUTPUT_DIR}"

echo "🌱 Preparing the SDK fork in ${SDK_DIR}"
if [ -d "${SDK_DIR}/.git" ]; then
  git -C "${SDK_DIR}" fetch origin "${SDK_BRANCH}"
  git -C "${SDK_DIR}" checkout "${SDK_BRANCH}"
  git -C "${SDK_DIR}" reset --hard "origin/${SDK_BRANCH}"
else
  git clone --branch "${SDK_BRANCH}" \
    https://github.com/firecodeing/bitwarden-sdk-swift.git "${SDK_DIR}"
fi

echo "🔨 Building the macOS FFI slice (this can take a while on a cold build)"
(cd "${SDK_DIR}" && SDK_INTERNAL_REF="${SDK_INTERNAL_REF}" ./Scripts/build-macos-ffi.sh "${OUTPUT_DIR}")

rm -rf "${OUTPUT_DIR}/BitwardenFFI.xcframework"
unzip -qo "${OUTPUT_DIR}/BitwardenFFI.xcframework.zip" -d "${OUTPUT_DIR}"

export XCFRAMEWORK_PATH="${OUTPUT_DIR}/BitwardenFFI.xcframework"
echo "📌 Pointing the BitwardenFFI binary target at ${XCFRAMEWORK_PATH}"
perl -0777 -pi -e '
  my $path = $ENV{XCFRAMEWORK_PATH};
  s{\.binaryTarget\(\s*name: "BitwardenFFI",\s*url: "[^"]*",\s*checksum: "[^"]*"\),}{.binaryTarget(
            name: "BitwardenFFI",
            path: "$path"),}s
' "${SDK_DIR}/Package.swift"

grep -A2 "binaryTarget" "${SDK_DIR}/Package.swift"

echo ""
echo "✅ Done. Regenerate the projects and build the macOS app with:"
echo "   LOCAL_SDK_SWIFT=true ./Scripts/bootstrap.sh"
echo "   ./Scripts/build.sh project-pm.yml BitwardenMac Mac"
