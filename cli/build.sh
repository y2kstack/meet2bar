#!/bin/zsh
set -e
cd "$(dirname "$0")"
SDK=${OBSBOT_SDK:?"Set OBSBOT_SDK to your libdev SDK folder, e.g. export OBSBOT_SDK=~/Downloads/libdev_v2.1.0_8"}
LIBDIR=$SDK/macos/macos/arm64-release
clang++ -std=c++17 -O2 meet2ctl.cpp -I$SDK/include -I$SDK/include/dev -I$SDK/include/util \
  -L$LIBDIR -ldev -Xlinker -rpath -Xlinker @executable_path -o meet2ctl
cp $LIBDIR/libdev.dylib .
codesign --force -s - libdev.dylib meet2ctl
echo "built meet2ctl ✅  try: ./meet2ctl status"
