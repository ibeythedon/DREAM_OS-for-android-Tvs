# DreamOS Remote for iPhone

This is a native SwiftUI remote for Webmote. The TV continues to host the Webmote service; the iPhone draws its own size-aware black remote interface and calls the paired TV's local API for keys, volume, apps, and status. It adds strong command haptics and an ActivityKit Live Activity with the TV name, foreground app, and volume. On an iPhone model with Dynamic Island, that Live Activity appears there; other supported iPhones show it on the Lock Screen.

The minimal app icon is stored in `DreamOSRemote/Sources/App/Assets.xcassets/AppIcon.appiconset/`; its editable vector artwork is `DreamOSRemote/Design/AppIcon.svg`.

![DreamOS Remote app icon](DreamOSRemote/Sources/App/Assets.xcassets/AppIcon.appiconset/AppIcon.png)

The remote page and pairing API remain the ones served by Webmote. On first launch, enter the address shown on the TV (for example, `192.168.1.20:8080`). The phone and TV must be on the same local network. Pair with the PIN shown by Webmote. The app stores the address locally on the iPhone.

## Build an unsigned IPA

The repository includes a macOS GitHub Actions workflow at `.github/workflows/ios-unsigned-ipa.yml`. Run **Build unsigned iOS IPA** from the Actions tab. It creates an unsigned `.ipa` artifact that can be signed for your device with your chosen sideloading/signing tool. This artifact is not ready to install until signed and provisioned.

The current unsigned build is also checked into [`releases/DreamOSRemote-unsigned.ipa`](releases/DreamOSRemote-unsigned.ipa); its checksum is in [`releases/SHA256SUMS`](releases/SHA256SUMS).

The workflow uses macOS, Xcode, and XcodeGen because Apple does not provide Xcode or iOS SDK tooling for Windows. To build locally, install Xcode and XcodeGen on a Mac, then:

```sh
cd ios/DreamOSRemote
xcodegen generate
xcodebuild -project DreamOSRemote.xcodeproj -scheme DreamOSRemote \
  -sdk iphoneos -configuration Release -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO \
  -derivedDataPath build build
```

The unsigned app can then be packaged under a `Payload/` folder with an `.ipa` suffix. For device installation, sign the app and its Live Activity extension together and include a provisioning profile for the app's bundle ID `com.dreamos.webmote`.

## Notes

- Minimum deployment target: iOS 16.1. Live Activities must be allowed in iOS settings. Dynamic Island presentation requires an iPhone model with Dynamic Island.
- The ActivityKit status updates while the remote page is active and polling the TV. iOS controls how long Live Activities remain visible.
- On iOS 17 and newer, expand the Dynamic Island to use the volume down/up buttons. These send the paired Webmote volume command over the local network; the pairing key stays in the iPhone Keychain and is not stored in Live Activity data.
- The iOS app uses only local HTTP/HTTPS connections to the selected TV host. It does not discover or contact other devices.
- The native app hides browser chrome, keeps iOS status indicators visible, and respects display cutouts and home-indicator safe areas.
- The remote view uses a circular directional pad with tappable arrows and a center OK control, plus directional swipes. The shortcut row only shows Netflix, YouTube, or Prime Video when the paired TV reports that app as installed; app icons sit on black tiles and fall back to a letter mark if unavailable.
- The bottom bar follows the reference with Remote, Apps, Cast, and Settings. The compact remote also includes Setup, Source, Exit, and CH-LIST side buttons; Source opens TV Settings because the current Webmote service does not expose a direct input picker, and CH-LIST opens the app list. The CH rocker sends up/down navigation keys, so channel switching depends on the TV's current screen.
- App shortcuts use black logo tiles and show only Netflix, YouTube, and Prime Video when the paired TV reports them as installed.
- Signing, provisioning, and installation on iPhone are not performed by the unsigned build workflow.
