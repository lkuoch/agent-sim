#!/usr/bin/env bash
# Run the accessibility walk's tests on a Mac: hooks/ax.c against stand-in UIView objects, built for macOS.
#
#   hooks/test.sh
set -Eeuo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
[ "$(uname -s)" = Darwin ] || { echo "hooks/test.sh: needs macOS (clang with the macOS SDK)" >&2; exit 1; }
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
clang -fblocks -Wall -Wno-unused-function -framework Foundation -lobjc -o "$out/ax_walk_test" test/ax_walk_test.m
"$out/ax_walk_test"
