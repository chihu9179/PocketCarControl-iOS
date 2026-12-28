#!/usr/bin/env bash
# Build PocketCarControl iOS 16 .tipa / .ipa on macOS (Xcode + Homebrew).
# Usage:
#   bash Scripts/build_tipa.sh
#   ENT_MODE=full bash Scripts/build_tipa.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

APP_NAME="PocketCarControl"
SCHEME="PocketCarControl"
BUILD_DIR="$ROOT/build"
ENT_MODE="${ENT_MODE:-minimal}"

# 仓库里的图标以 base64 文本保存（icon-1024.png.b64），构建前还原成 PNG
ICON_DIR="$ROOT/Resources/Assets.xcassets/AppIcon.appiconset"
if [ ! -f "$ICON_DIR/icon-1024.png" ] && [ -f "$ICON_DIR/icon-1024.png.b64" ]; then
  openssl base64 -d -in "$ICON_DIR/icon-1024.png.b64" -out "$ICON_DIR/icon-1024.png"
fi

if [ "$ENT_MODE" = "full" ]; then
  ENT="$ROOT/PocketCarControl.entitlements"
else
  ENT="$ROOT/PocketCarControl.minimal.entitlements"
fi

echo "==> [1/4] xcodegen generate"
if ! command -v xcodegen >/dev/null 2>&1; then
  echo "missing xcodegen: brew install xcodegen"; exit 1
fi
xcodegen generate

echo "==> [2/4] xcodebuild (Release, arm64, iphoneos)"
rm -rf "$BUILD_DIR"
xcodebuild \
  -project "$APP_NAME.xcodeproj" \
  -scheme "$SCHEME" \
  -configuration Release \
  -sdk iphoneos \
  -derivedDataPath "$BUILD_DIR" \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" \
  ONLY_ACTIVE_ARCH=NO ARCHS=arm64 \
  build

APP_PATH="$BUILD_DIR/Build/Products/Release-iphoneos/$APP_NAME.app"
if [ ! -d "$APP_PATH" ]; then
  echo "build failed: no $APP_PATH"; exit 1
fi

echo "==> [3/4] ldid inject entitlements ($ENT_MODE)"
LDID="$(command -v ldid || true)"
if [ -z "$LDID" ]; then
  echo "missing ldid: brew install ldid-procursus"; exit 1
fi
"$LDID" -S"$ENT" "$APP_PATH/$APP_NAME"
echo "---- entitlements ----"
"$LDID" -e "$APP_PATH/$APP_NAME" || true

echo "==> [4/4] package .tipa / .ipa"
rm -rf "$BUILD_DIR/Payload" "$BUILD_DIR/$APP_NAME.tipa" "$BUILD_DIR/$APP_NAME.ipa"
mkdir -p "$BUILD_DIR/Payload"
cp -R "$APP_PATH" "$BUILD_DIR/Payload/"
( cd "$BUILD_DIR" && zip -qry "$APP_NAME.tipa" Payload )
cp "$BUILD_DIR/$APP_NAME.tipa" "$BUILD_DIR/$APP_NAME.ipa"

echo "OK -> $BUILD_DIR/$APP_NAME.tipa"
echo "把 .tipa 传到手机，用 TrollStore 打开安装。"
