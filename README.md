# School Clock (iOS)

A native SwiftUI school timetable/countdown app. The timetable is stored locally with `UserDefaults`; no account or internet connection is needed for normal use.

## Build on Windows using GitHub Actions

1. Create a private GitHub repository and upload the contents of this folder.
2. Open the repository's **Actions** tab and enable workflows if prompted.
3. Run **Build unsigned iOS IPA** from the Actions tab.
4. Download `SchoolClock-unsigned-ipa` from the completed workflow run.
5. Extract the downloaded artifact. The `.ipa` can be selected in Sideloadly.
6. Connect the iPhone by USB, open Sideloadly, select the IPA, enter your Apple ID when prompted, and start signing/installing.

The GitHub workflow builds on a hosted macOS runner. Sideloadly handles signing with your Apple ID. Free Apple ID signing generally needs refreshing every 7 days.

## Notes

- Deployment target: iOS 16.0 (works on supported newer iOS versions).
- Default timetable is sample data for Monday-Friday. Edit it in the app to match your actual school hours.
- The app updates its countdown while open. iOS may pause background app execution; local notifications are a separate optional feature.
- Automatic local notification scheduling is not included in this starter version; the countdown works while the app is open.
