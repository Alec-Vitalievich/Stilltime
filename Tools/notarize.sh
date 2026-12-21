#!/bin/bash
set -euo pipefail
umask 077
: "${RUNNER_TEMP:?}" "${DEVELOPER_ID_P12_BASE64:?}" "${P12_PASSWORD:?}" "${APPLE_TEAM_ID:?}" "${APPLE_ID:?}" "${APPLE_APP_PASSWORD:?}"
work=$(mktemp -d "$RUNNER_TEMP/stilltime.XXXXXXXX")
keychain="$work/signing.keychain-db"
password=$(openssl rand -hex 32)
original=()
while IFS= read -r entry; do
    original+=("$entry")
done < <(security list-keychains -d user | sed -E 's/^[[:space:]]*"//;s/"$//')
cleanup() {
    security list-keychains -d user -s "${original[@]}" || true
    security delete-keychain "$keychain" || true
    rm -f "$work/identity.p12"
}
trap cleanup EXIT
security create-keychain -p "$password" "$keychain"
security set-keychain-settings -lut 1200 "$keychain"
security unlock-keychain -p "$password" "$keychain"
security list-keychains -d user -s "$keychain" "${original[@]}"
printf '%s' "$DEVELOPER_ID_P12_BASE64" | base64 -D > "$work/identity.p12"
security import "$work/identity.p12" -k "$keychain" -P "$P12_PASSWORD" -T /usr/bin/codesign >/dev/null
rm -f "$work/identity.p12"
unset DEVELOPER_ID_P12_BASE64 P12_PASSWORD
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$password" "$keychain" >/dev/null
identity=$(security find-identity -v -p codesigning "$keychain" |
    awk -v team="($APPLE_TEAM_ID)" '/"Developer ID Application: / && index($0,team) {print $2}')
[[ "$identity" =~ ^[A-Fa-f0-9]{40}$ ]] || { echo "Expected one valid Developer ID Application identity for this team"; exit 1; }
app=Stilltime.app
for bundle in "$app/Contents/PlugIns/Stilltime.saver" "$app"; do
    codesign --force --options runtime --timestamp --sign "$identity" "$bundle"
done
codesign --verify --strict --deep "$app"
ditto -c -k --keepParent "$app" "$work/submission.zip"
xcrun notarytool submit "$work/submission.zip" --apple-id "$APPLE_ID" --team-id "$APPLE_TEAM_ID" \
    --password "$APPLE_APP_PASSWORD" --wait --timeout 45m --output-format json > "$work/result.json"
status=$(plutil -extract status raw "$work/result.json")
echo "Apple submission $(plutil -extract id raw "$work/result.json") — $status"
[[ "$status" == Accepted ]] || exit 1
xcrun stapler staple "$app"
xcrun stapler validate "$app"
ditto -c -k --keepParent "$app" Stilltime-Mac.zip
