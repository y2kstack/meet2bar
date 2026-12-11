#!/bin/zsh
set -e
cd "$(dirname "$0")"
SDK=${OBSBOT_SDK:?"Set OBSBOT_SDK to your libdev SDK folder, e.g. export OBSBOT_SDK=~/Downloads/libdev_v2.1.0_8"}
LIBDIR=$SDK/macos/macos/arm64-release
clang++ -std=c++17 -O2 -c meet2core.cpp -I$SDK/include -I$SDK/include/dev -I$SDK/include/util -o meet2core.o
swiftc -parse-as-library -O Meet2Bar.swift meet2core.o \
  -import-objc-header meet2core.h \
  -L$LIBDIR -ldev -lc++ \
  -Xlinker -rpath -Xlinker @executable_path/../Frameworks \
  -o Meet2Bar
pkill Meet2Bar 2>/dev/null || true
mkdir -p Meet2Bar.app/Contents/MacOS Meet2Bar.app/Contents/Frameworks
cp Meet2Bar Meet2Bar.app/Contents/MacOS/
cp Info.plist Meet2Bar.app/Contents/
cp $LIBDIR/libdev.dylib Meet2Bar.app/Contents/Frameworks/
codesign --force -s - Meet2Bar.app/Contents/Frameworks/libdev.dylib
codesign --force --deep -s - Meet2Bar.app
open Meet2Bar.app
echo "built ✅"
