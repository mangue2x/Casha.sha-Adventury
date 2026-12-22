#!/usr/bin/env bash
# Compila o molde do iPhone. Só roda em Mac com Xcode. Ver tools/iphone_molde.py.
# Uso: GODOT=/caminho/godot tools/iphone_molde.sh saida.zip
set -euo pipefail
SAIDA="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
cd "$(dirname "$0")/.."
mkdir -p build/ios
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --export-release iOS build/ios/casha.ipa
xcodebuild -version
xcodebuild -project build/ios/casha.xcodeproj -scheme casha -configuration Release \
  -sdk iphoneos -destination 'generic/platform=iOS' -derivedDataPath build/dd \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" build | tail -40
APP=build/dd/Build/Products/Release-iphoneos/casha.app
lipo -info "$APP/casha"
rm "$APP/casha.pck"
(cd "$(dirname "$APP")" && zip -qry "$SAIDA" casha.app)
