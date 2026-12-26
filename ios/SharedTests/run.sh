#!/bin/sh
# Compiles ios/Shared for the Mac and runs its tests, which also check wordlist.json.
set -e
cd "$(dirname "$0")/.."
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT
swiftc -O Shared/*.swift SharedTests/main.swift -o "$out/tests"
"$out/tests" ../wordlist.json
