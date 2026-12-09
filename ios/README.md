# DreamOS Remote for iPhone

This is a native SwiftUI remote for Webmote. The TV continues to host the Webmote service; the iPhone draws its own size-aware black remote interface and calls the paired TV's local API for keys, volume, brightness, HDMI input, apps, and status. It adds strong command haptics and an ActivityKit Live Activity with the TV name, foreground app, and volume. On an iPhone model with Dynamic Island, that Live Activity appears there; other supported iPhones show it on the Lock Screen.

The minimal app icon is stored in `DreamOSRemote/Sources/App/Assets.xcassets/AppIcon.appiconset/`; its editable vector artwork is `DreamOSRemote/Design/AppIcon.svg`.

![DreamOS Remote 2.0 simulator preview](releases/DreamOSRemote-v2.0-preview.png)

![DreamOS Remote app icon](DreamOSRemote/Sources/App/Assets.xcassets/AppIcon.appiconset/AppIcon.png)

The remote page and pairing API remain the ones served by Webmote. On first launch, enter the address shown on the TV (for example, `192.168.1.20:8080`). The phone and TV must be on the same local network. Pair with the PIN shown by Webmote. The app stores the address locally on the iPhone.

## Build an unsigned IPA

The repository includes a macOS GitHub Actions workflow at `.github/workflows/ios-unsigned-ipa.yml`. Run **Build unsigned iOS IPA** from the Actions tab. It creates an unsigned `.ipa` artifact that can be signed for your device with your chosen sideloading/signing tool. This artifact is not ready to install until signed and provisioned.

The checked-in IPA and `SHA256SUMS` are the v2.0 baseline. The v2.0.1 IPA and v0.8.1 TV-host APK are attached to the previous GitHub release; later builds are available from the Actions workflow.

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
- On iOS 17 and newer, expand the Dynamic Island and tap one of eleven volume levels (0–100%). Apple's Live Activity API does not expose a draggable slider. The levels send the paired Webmote volume command over the local network; the pairing key stays in the iPhone Keychain and is not stored in Live Activity data.
- The iOS app uses only local HTTP/HTTPS connections to the selected TV host. It does not discover or contact other devices.
- The native app hides browser chrome, keeps iOS status indicators visible, and respects display cutouts and home-indicator safe areas.
- The remote view uses a larger square glass touchpad: swipe to send directional navigation, or tap to send OK. The shortcut row shows Netflix and YouTube when the paired TV reports them as installed, plus a PlayStation shortcut for HDMI 1. The app uses crisp vector marks on black tiles, including the PlayStation PS logo, while the Apps page uses TV-reported app icons. Version 2.0.2 applies brightness while sliding and shows the mute state in the header. The brightness slider requires the companion host update and its Display brightness permission. Host v0.8.3 uses Android accessibility focus, taps and a directional touch-swipe fallback. Apps that do not expose accessible controls and ignore touch input may still require the TV's physical remote.
- The bottom bar contains Remote, Apps, More, and Settings. The remote has a larger center swipe/tap pad, a full-width horizontal volume slider with a live level readout, and volume, channel, home, playback, and back controls. More contains Recent Apps, Keyboard, and Number Pad shortcuts.
- Signing, provisioning, and installation on iPhone are not performed by the unsigned build workflow.
