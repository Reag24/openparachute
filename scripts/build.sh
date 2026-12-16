#!/bin/sh
# Build script that does NOT require SwiftPM/Xcode: uses swiftc directly.
# (This machine has Command Line Tools only; `swift build` fails on xcrun --show-sdk-platform-path.)
set -e
cd "$(dirname "$0")/.."
SDK="$(xcrun --sdk macosx --show-sdk-path)"
mkdir -p build

echo "→ compiling OpenSkydiveCore"
swiftc -emit-module -emit-library -module-name OpenSkydiveCore -sdk "$SDK" \
  Sources/OpenSkydiveCore/*.swift \
  -o build/libOpenSkydiveCore.dylib \
  -emit-module-path build/OpenSkydiveCore.swiftmodule

echo "→ compiling OpenSkydive app"
swiftc -O -sdk "$SDK" -I build -L build -lOpenSkydiveCore \
  -Xlinker -rpath -Xlinker @executable_path \
  -o build/OpenSkydive Sources/OpenSkydive/main.swift

echo "→ compiling tests"
swiftc -sdk "$SDK" -I build -L build -lOpenSkydiveCore \
  -Xlinker -rpath -Xlinker "$PWD/build" \
  -o build/OpenSkydiveTests Tests/OpenSkydiveCoreTests/*.swift

echo "→ running tests"
./build/OpenSkydiveTests

echo "OK: build/OpenSkydive"
