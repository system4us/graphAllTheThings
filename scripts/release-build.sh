#!/bin/sh
# Builds the release binaries of every platform, plus checksums.txt, into <out-dir>. gatt needs CGO (tree-sitter), so
# this runs in an image that has the C toolchain of each target (ghcr.io/goreleaser/goreleaser-cross) and expects the
# web app already built into internal/webui/dist (`make ui`).
#
#   scripts/release-build.sh <tag> [out-dir]
#
# Locally, from the repo root:
#   docker run --rm -v "$PWD":/src -w /src --entrypoint sh -e HOME=/tmp -e GOFLAGS=-buildvcs=false -e CGO_ENABLED=1 \
#     ghcr.io/goreleaser/goreleaser-cross:v1.25.9 scripts/release-build.sh v0.0.0-dev dist
set -eu

version="${1:?usage: release-build.sh <tag> [out-dir]}"
out="${2:-dist}"

if [ ! -f internal/webui/dist/index.html ]; then
  echo "the web app is not built into internal/webui/dist: run 'make ui' first" >&2
  exit 1
fi

rm -rf "$out"
mkdir -p "$out"

# goos goarch C-compiler C++-compiler
build() {
  ext=""
  [ "$1" = windows ] && ext=".exe"
  echo "building gatt-$1-$2$ext"
  GOOS=$1 GOARCH=$2 CC=$3 CXX=$4 CGO_ENABLED=1 \
    go build -trimpath -ldflags "-s -w -X main.version=$version" -o "$out/gatt-$1-$2$ext" ./cmd/gatt
}

build linux amd64 gcc g++
build linux arm64 aarch64-linux-gnu-gcc aarch64-linux-gnu-g++
build windows amd64 x86_64-w64-mingw32-gcc x86_64-w64-mingw32-g++
build darwin amd64 o64-clang o64-clang++
build darwin arm64 oa64-clang oa64-clang++

(cd "$out" && sha256sum gatt-* > checksums.txt)
cat "$out/checksums.txt"
