#!/bin/bash
# Builds adb for macOS on Apple Silicon from pinned public source.
# Usage: adb/build.sh <work folder> <output folder>
set -euo pipefail

work=$(mkdir -p "$1" && cd "$1" && pwd)
output=$(mkdir -p "$2" && cd "$2" && pwd)
prefix="$work/prefix"
jobs=$(sysctl -n hw.ncpu)
export MACOSX_DEPLOYMENT_TARGET=12.0

# name, address, commit
fetch() {
  [ -d "$work/$1" ] && return
  git init -q "$work/$1"
  git -C "$work/$1" fetch -q --depth 1 "$2" "$3"
  git -C "$work/$1" checkout -q FETCH_HEAD
  [ "$(git -C "$work/$1" rev-parse HEAD)" = "$3" ]
}

# source folder, more CMake options
install_static() {
  local source=$1 name
  shift
  name=$(echo "$source" | tr / -)
  cmake -S "$work/$source" -B "$work/build-$name" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$prefix" \
    -DCMAKE_PREFIX_PATH="$prefix" -DBUILD_SHARED_LIBS=OFF \
    -DCMAKE_POLICY_VERSION_MINIMUM=3.5 "$@"
  cmake --build "$work/build-$name" --parallel "$jobs"
  cmake --install "$work/build-$name" > /dev/null
}

fetch protobuf https://github.com/protocolbuffers/protobuf f5de0a0495faa63b4186fc767324f8b9a7bf4fc4 # v29.5
fetch brotli https://github.com/google/brotli ed738e842d2fbdf2d6459e39267a633c4a9b2f5d # v1.1.0
fetch lz4 https://github.com/lz4/lz4 ebb370ca83af193212df4dcbadcc5d87bc0de2f0 # v1.10.0
fetch zstd https://github.com/facebook/zstd f8745da6ff1ad1e7bab384bd1f9d742439278e99 # v1.5.7
fetch android-tools https://github.com/nmeum/android-tools 376103af28f505d73b3a7fceec21d3c3af549c43 # 37.0.1
git -C "$work/protobuf" submodule update -q --init --depth 1 third_party/abseil-cpp third_party/googletest
# CMake drops the repeated "-Xarch_x86_64", which leaves Intel flags for the ARM build.
sed -i '' 's/IN ITEMS "x86_64" "arm64"/IN ITEMS "arm64"/' \
  "$work/protobuf/third_party/abseil-cpp/absl/copts/AbseilConfigureCopts.cmake"
git -C "$work/android-tools" submodule update -q --init --depth 1

install_static protobuf -Dprotobuf_BUILD_TESTS=OFF -Dprotobuf_ABSL_PROVIDER=module \
  -DABSL_PROPAGATE_CXX_STD=ON -DCMAKE_CXX_STANDARD=20 -Dprotobuf_WITH_ZLIB=OFF
install_static brotli -DBROTLI_DISABLE_TESTS=ON
install_static lz4/build/cmake -DLZ4_BUILD_CLI=OFF -DLZ4_BUILD_LEGACY_LZ4C=OFF -DBUILD_STATIC_LIBS=ON
install_static zstd/build/cmake -DZSTD_BUILD_PROGRAMS=OFF -DZSTD_BUILD_SHARED=OFF -DZSTD_BUILD_TESTS=OFF

# The own libraries come first, so nothing links to Homebrew's copies.
export PKG_CONFIG_PATH="$prefix/lib/pkgconfig"
cmake -S "$work/android-tools" -B "$work/build-adb" -G Ninja \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH="$prefix" \
  -DANDROID_TOOLS_USE_BUNDLED_FMT=ON -DANDROID_TOOLS_USE_BUNDLED_LIBUSB=ON \
  -DANDROID_TOOLS_ADB_ENABLE_MDNS=OFF \
  -DCMAKE_CXX_FLAGS="-I$work/protobuf/third_party/googletest/googletest/include"
# "-k 0" reports every problem in one run. Only googletest's headers are used.
cmake --build "$work/build-adb" --target adb --parallel "$jobs" -- -k 0

cp "$work/build-adb/vendor/adb" "$output/adb"
strip -x "$output/adb"
codesign --force --sign - "$output/adb"

mkdir -p "$output/licences"
for project in protobuf protobuf/third_party/abseil-cpp brotli lz4/lib zstd android-tools \
  android-tools/vendor/{adb,core,libbase,libprocinfo,libziparchive,logging,boringssl,fmtlib,libusb}; do
  for file in "$work/$project"/{LICENSE*,NOTICE*,COPYING*}; do
    [ -f "$file" ] && cp "$file" "$output/licences/$(echo "$project" | tr / -)-$(basename "$file")"
  done
done
{
  for project in protobuf protobuf/third_party/abseil-cpp brotli lz4 zstd android-tools; do
    echo "$project $(git -C "$work/$project" rev-parse HEAD)"
  done
  git -C "$work/android-tools" ls-tree HEAD vendor/ | awk '$2 == "commit" { print "android-tools/" $4, $3 }'
} > "$output/sources.txt"
