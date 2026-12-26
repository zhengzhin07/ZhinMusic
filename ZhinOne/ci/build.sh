#!/bin/bash
set -euo pipefail
export RUNNER_TEMP="${RUNNER_TEMP:-$(mktemp -d)}"
mkdir -p build
xcodebuild -version
name=Unified
mkdir -p "build/$name"
common=(-fobjc-arc -Wall -Wextra -Wno-unused-parameter -Wno-deprecated-declarations -Werror -fmodules -O2 -framework UIKit -framework Foundation -framework QuartzCore -framework PhotosUI -framework Photos -framework ImageIO -framework UniformTypeIdentifiers -framework MediaPlayer)
link_probe(){
    sdk=$(xcrun --sdk "$1" --show-sdk-path)
    xcrun --sdk "$1" clang -target "$2" -isysroot "$sdk" "${common[@]}" -dynamiclib "$RUNNER_TEMP/Entry.m" Engine.m Lyrics.m Features.m Menu.m Preferences.m Themes/*.m -I. -Wl,-install_name,@rpath/ZhinMusic.dylib -o "$3"
    codesign --force -s - --timestamp=none "$3"
    codesign --verify --strict "$3"
}
sed "s/^%ctor/__attribute__((constructor)) static void ZMThemeBoot(void)/" Tweak.x > "$RUNNER_TEMP/Entry.m"
out=build/$name/ZhinMusic.dylib
link_probe iphoneos arm64-apple-ios17.0 "$out"
xcrun lipo "$out" -verify_arch arm64
xcrun otool -L "$out"
xcrun otool -l "$out" > "$RUNNER_TEMP/load.txt"
grep -E '__init_offsets|__mod_init_func' "$RUNNER_TEMP/load.txt"
(cd "build/$name"; shasum -a 256 ZhinMusic.dylib > SHA256SUMS.txt; echo "${GITHUB_SHA:-local}" > SOURCE.txt)
if [[ "${1:-}" == '--device-only' ]]; then exit 0; fi
app="$RUNNER_TEMP/$name/ZhinMusic.app"
mkdir -p "$app"
bundle=com.zhinmusic.theme.fixture$name
cat > "$app/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>ZhinMusic</string>
<key>CFBundleIdentifier</key><string>$bundle</string>
<key>CFBundleName</key><string>ZhinMusic</string>
<key>CFBundleShortVersionString</key><string>20.0</string>
<key>CFBundleVersion</key><string>13</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>UIDeviceFamily</key><array><integer>1</integer></array>
<key>LSRequiresIPhoneOS</key><true/>
<key>UILaunchScreen</key><dict/>
<key>MinimumOSVersion</key><string>17.0</string>
<key>UIApplicationSceneManifest</key><dict>
<key>UIApplicationSupportsMultipleScenes</key><false/>
<key>UISceneConfigurations</key><dict>
<key>UIWindowSceneSessionRoleApplication</key><array><dict>
<key>UISceneConfigurationName</key><string>Studio</string>
<key>UISceneDelegateClassName</key><string>LiveHost</string>
</dict></array></dict></dict>
</dict></plist>
EOF
xcrun simctl list devices available -j > "$RUNNER_TEMP/devices.json"
device=$(python3 - "$RUNNER_TEMP/devices.json" <<'PY'
import json,sys
devices=json.load(open(sys.argv[1]))['devices']
models=[(key,d['name'],d['udid']) for key,devs in devices.items() if '.iOS-' in key for d in devs if d['name'].startswith('iPhone')]
if not models:sys.exit('No iOS simulators found')
key,model,udid=max(models,key=lambda d:(d[0],d[1]=='iPhone 16 Pro',d[1]=='iPhone 16'))
print(model,key,file=sys.stderr)
print(udid)
PY
)
xcrun simctl bootstatus "$device" -b  > "$RUNNER_TEMP/boot.txt" 2>&1 &
boot_pid=$!
mkdir -p "$app/Frameworks"
lib="$app/Frameworks/ZhinMusic.dylib"
sim="$(uname -m)-apple-ios17.0-simulator"
link_probe iphonesimulator "$sim" "$lib"
xcrun --sdk iphonesimulator clang -target "$sim" -isysroot "$sdk" "${common[@]}" ci/Fixture.m -Wl,-needed_library,"$lib" -Wl,-rpath,@executable_path/Frameworks -o "$app/ZhinMusic"
codesign --force -s - "$app"
wait "$boot_pid"
xcrun simctl uninstall "$device" "$bundle" 2>/dev/null || true
xcrun simctl install "$device" "$app"
docs="$(xcrun simctl get_app_container "$device" "$bundle" data)/Documents"
xcrun simctl launch --stderr="$RUNNER_TEMP/errors.txt" "$device" "$bundle"
for try in {1..60}; do
  if test -s "$docs/Result.txt"; then break; fi
  sleep 1
done
tail -n 16 "$RUNNER_TEMP/errors.txt" || true
cat "$docs/Result.txt"
grep -q '^PASS' "$docs/Result.txt"
cp "$docs/Result.txt" "build/$name/Simulator.txt"
for shot in Menu Home Studio Combined MixedMenu Player Variant Default Lyrics; do test -s "$docs/$shot.jpg"; cp "$docs/$shot.jpg" "build/$name/"; done
xcrun simctl terminate "$device" "$bundle" || true
xcrun simctl uninstall "$device" "$bundle"

