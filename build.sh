#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app="Stilltime.app/Contents"
saver="$app/PlugIns/Stilltime.saver/Contents"
mkdir -p .build/Icon.iconset "$app"/{Resources,MacOS} "$saver"/{Resources,MacOS}
flags=(-target "$(uname -m)-apple-macos14.0" -module-cache-path .build/cache -O)
xcrun swiftc -module-cache-path .build/cache Tools/Icon.swift -o .build/icon
.build/icon
iconutil -c icns .build/Icon.iconset -o "$app/Resources/Stilltime.icns"
cp Assets/Coast.png "$app/Resources/"
cp Tools/App.plist "$app/Info.plist"
cp Tools/Saver.plist "$saver/Info.plist"
xcrun swiftc "${flags[@]}" -module-name StilltimeModule -emit-library -Xlinker -bundle Sources/{Scene,Saver}.swift -o "$saver/MacOS/Stilltime"
codesign --force --sign - "$app/PlugIns/Stilltime.saver"
xcrun swiftc "${flags[@]}" -module-name StilltimeEditor Sources/{App,Editor,Preview,Scene,Installer}.swift -o "$app/MacOS/Stilltime"
codesign --force --sign - Stilltime.app
codesign --verify --strict --deep Stilltime.app
if [[ "${1:-}" == test ]]; then
    xcrun swiftc -module-cache-path .build/cache Sources/{Scene,Installer,Editor,Preview}.swift Tests/Smoke.swift -o .build/smoke
    .build/smoke
    codesign --verify --strict .build/Tests/Stilltime.saver
fi
