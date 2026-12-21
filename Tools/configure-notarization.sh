#!/bin/bash
# Run on a trusted Mac with GitHub CLI authenticated. No secrets in command history.
set -euo pipefail
repo=Alec-Vitalievich/Stilltime
envname=notarization
[[ -t 0 && -s "${1:-}" ]] || { echo 'Run in Terminal with the path to a password-protected Developer ID Application .p12 file.'; exit 1; }
gh auth status >/dev/null
echo "This uploads your signing identity and Apple credentials to $repo / $envname."
echo "Only continue if you trust everyone who can modify main and its workflows."
read -r -p 'Upload credentials and start the Stilltime release? Type YES to continue: ' confirm
[[ "$confirm" == YES ]] || exit 1
for key in P12_PASSWORD APPLE_TEAM_ID APPLE_ID APPLE_APP_PASSWORD; do
    read -rs -p "$key (hidden): " value
    echo
    [[ -n "$value" ]] || exit 1
    printf '%s' "$value" | gh secret set "$key" -R "$repo" --env "$envname"
    unset value
done
base64 -i "$1" | tr -d '\n' | gh secret set DEVELOPER_ID_P12_BASE64 -R "$repo" --env "$envname"
gh workflow run mac-release.yml -R "$repo" --ref main
