#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

if ! command -v xcodegen >/dev/null 2>&1; then
  echo "缺少 XcodeGen，请先执行：brew install xcodegen"
  exit 1
fi

xcodegen generate

xcodebuild \
  -project AirBridge.xcodeproj \
  -scheme AirBridge \
  -sdk iphoneos \
  -configuration Release \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  -derivedDataPath build

rm -rf Payload AirBridge.ipa
mkdir -p Payload
cp -R build/Build/Products/Release-iphoneos/AirBridge.app Payload/
zip -qr AirBridge.ipa Payload

echo "已生成：$(pwd)/AirBridge.ipa"
