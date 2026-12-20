#!/usr/bin/env bash
# Builds the unsigned IPA on a macOS runner: XcodeGen generates the project,
# xcodebuild links MyDouyinCore.xcframework, and the .app is zipped as Payload.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

if ! command -v xcodegen >/dev/null 2>&1; then
  brew install xcodegen
fi

VERSION="$(sed -n 's/^ *MARKETING_VERSION: *"\{0,1\}\([^"]*\)"\{0,1\}.*/\1/p' ios/project.yml | head -1)"
BUILD="${GITHUB_RUN_NUMBER:-1}"
VERSION="${VERSION:-2.0.0}"

echo "AidenK $VERSION ($BUILD)"

(
  cd ios
  xcodegen generate
)

xcodebuild -version
xcrun --sdk iphoneos --show-sdk-version

rm -rf build
mkdir -p build

xcodebuild \
  -project ios/AidenK.xcodeproj \
  -scheme AidenK \
  -configuration Release \
  -sdk iphoneos \
  -derivedDataPath build/DerivedData \
  -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  DEVELOPMENT_TEAM="" \
  build | tee build/xcodebuild.log

APP_PATH="build/DerivedData/Build/Products/Release-iphoneos/AidenK.app"
if [ ! -d "$APP_PATH" ]; then
  echo "missing $APP_PATH" >&2
  exit 1
fi

rm -rf build/Payload
mkdir -p build/Payload
cp -R "$APP_PATH" build/Payload/AidenK.app
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $BUILD" build/Payload/AidenK.app/Info.plist || true

IPA="build/AidenK-${VERSION}b${BUILD}-unsigned.ipa"
(cd build && zip -qry "$(basename "$IPA")" Payload)
du -h "$IPA"
echo "IPA=$IPA" >> "${GITHUB_ENV:-/dev/null}"
