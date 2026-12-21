# Stilltime

Turn a photo into a Mac screen saver with an optional clock and date. Choose a picture, adjust its framing and dimming, then preview the result full screen. Stilltime runs locally without a network connection or account.

[Interactive preview](https://alec-vitalievich.github.io/Stilltime/) · [Download for Mac](https://github.com/Alec-Vitalievich/Stilltime/releases/latest/download/Stilltime-Mac.zip) · [Release notes](https://github.com/Alec-Vitalievich/Stilltime/releases/latest)

![Stilltime editor showing the Pacific dusk screen saver](Preview.png)

## Install

The ZIP is built for **Apple silicon Macs with macOS 14 or later**. Check the release notes for signing status. Version 1.0 is ad hoc signed and macOS may prevent it from opening. You can also build from the source below.

Unzip the download and move Stilltime.app to Applications. Open it to configure and install the screen saver.

1. Click **Choose Image…** (⌘O) or drag a photo from Finder onto the preview. The included Pacific dusk image is also ready to use.
2. **Fill** crops from the center to cover the display. **Fit** shows the whole image with black margins as needed. Dim the photo to make a light clock easier to read.
3. Turn off **Clock** for a photo alone. Otherwise pick 12-hour or 24-hour time, seconds, date, typeface, size and color. The last color well opens the Mac color picker. The nine dots place the clock on the screen.
4. Click **Preview** (⌘P) to check the current display. Move the pointer, click or press a key to return. This preview does not lock the Mac.
5. Click **Install Screen Saver** (⌘S). In **System Settings → Wallpaper → Screen Saver → Custom → Other**, select **Stilltime**. On macOS 14 and 15, look under **System Settings → Screen Saver**. Choose the idle delay under **Lock Screen**, leaving time before the display turns off. See [Apple’s screen saver guide](https://support.apple.com/guide/mac-help/mchl4b68853d/mac).
6. You can quit the editor. To change the saver, reopen Stilltime and click **Save Changes** after editing. If Settings was already open when you installed or updated the saver, close and reopen Settings to refresh the list. If a previous design persists, reselect Stilltime.

## Storage and removal

Starting in 1.0.1 the editor stores the selected image and settings in `~/Library/Screen Savers/.StilltimeData` beside the signed module. The first save migrates a 1.0 design. The image is rendered into a PNG with up to 6016 pixels on the long edge. Moving the original does not affect the installed saver. The file name is retained for display. Changes are saved only when you install or save. The editor does not change your wallpaper, lock settings or idle timer.

To remove it, choose another screen saver, then in Finder press ⇧⌘G and enter `~/Library/Screen Savers`. Move **Stilltime.saver** to the Trash. Remove **Stilltime.app** separately if you no longer want the editor.

## Build and test

With Xcode installed, run `./build.sh test` from this folder. It builds for the local CPU and checks the app and module signatures. The integration test installs and replaces a test saver under `.build/Tests`, loads it using ScreenSaver.framework and renders it there. It does not change System Settings. The build uses ad hoc signatures for local use and has not been notarized for distribution.

## Enable Apple notarization

Version 1.0 remains available until Apple accepts a newer build. Publishing is blocked when credentials are missing or any check fails.

1. With an active [Apple Developer Program membership](https://developer.apple.com/programs/), obtain a [Developer ID Application certificate](https://developer.apple.com/help/account/certificates/create-developer-id-certificates/). In Keychain Access → My Certificates, export that identity **with its private key** as a password-protected .p12. Keep it outside the repository.
2. Find your Team ID in [membership details](https://developer.apple.com/account/) and generate a dedicated [app-specific password](https://account.apple.com/) for notarization. Never use your normal Apple password.
3. From a trusted checkout in Terminal with GitHub CLI signed in, run `bash Tools/configure-notarization.sh "/path/to/Developer ID Application.p12"`. Enter the export password, Team ID, Apple Account email and app-specific password at the hidden prompts. It uploads encrypted secrets to the [main-only notarization environment](https://github.com/Alec-Vitalievich/Stilltime/settings/environments) and starts the pending release. Anyone who can change workflows on main could use those credentials. Restrict write access accordingly.
4. Alternatively set the environment secrets `DEVELOPER_ID_P12_BASE64` (base64 of the .p12), `P12_PASSWORD`, `APPLE_TEAM_ID`, `APPLE_ID` and `APPLE_APP_PASSWORD` manually, then run the release workflow on main. Never commit credentials or paste them into a ticket or chat.

The job signs the nested module first, then the editor, with hardened runtime and secure timestamps. It submits a ZIP using notarytool, requires Accepted, staples the ticket to the app, repacks it and checks the extracted app with stapler and Gatekeeper. If Apple rejects the build, use the submission ID with notarytool log to investigate. See [Apple’s notarization guide](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution).

## Automatic Mac releases

Push a higher version and build number to main in both `Tools/App.plist` and `Tools/Saver.plist`. For example, after version 1.0 and build 1, set `CFBundleShortVersionString` to 1.0.1 and `CFBundleVersion` to 2. The commit subject becomes the release note.

[Release Stilltime for Mac](https://github.com/Alec-Vitalievich/Stilltime/actions/workflows/mac-release.yml) builds and tests on Apple silicon, packs Stilltime.app, then extracts the ZIP and checks both binaries and signatures. On a new version it stages a draft, downloads the uploaded file and compares the bytes before publishing. Unchanged versions only run checks. The website and portfolio use the stable asset name `Stilltime-Mac.zip`. You can also run the workflow manually on main.
