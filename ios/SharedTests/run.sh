#!/bin/sh
# Compiles ios/Shared for the Mac and runs its tests.
set -e
cd "$(dirname "$0")/.."
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT
swiftc -O Shared/*.swift SharedTests/main.swift -o "$out/tests"
"$out/tests"
