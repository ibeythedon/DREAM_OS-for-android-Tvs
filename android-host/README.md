# DreamOS TV companion host

The DreamOS iPhone remote talks to Webmote running on the TV. Host v0.8.3 improves D-pad navigation in Android Settings and apps by using accessibility focus when ordinary TV focus is unavailable, a tap fallback for focused views that reject click actions, and a directional screen-swipe fallback for apps with no accessible focus nodes. An app must accept touch gestures for that last fallback to move its selection. It includes the two TV-side features used by remote 2.0:

- A paired `POST /api/brightness` control (0–100%), gated by Android's **Modify system settings** access.
- A paired `POST /api/input` control for HDMI 1, which is the PlayStation 5 input on the documented TCL RT2851 setup.
- Interactive-window lookup plus a spatial focus fallback for Settings screens that do not expose useful focus-search results.

It does not replace or disable the stock launcher or any TV package. The v0.8.1 APK is attached to DreamOS Remote 2.0.1. Build v0.8.3 from the source patch below; older host patch files are retained for earlier versions.

## Build from source

The source patch is based on the MIT-licensed [Webmote](https://github.com/maxhayim/webmote) commit `8f17fecce7baa7aa218cd1e47e873fc05eef2f4a`. It includes the DreamOS Webmote host customizations, brightness and HDMI 1 routes, and the Android 9 D-pad improvements. Apply it to that base:

```powershell
git clone https://github.com/maxhayim/webmote.git webmote
cd webmote
git checkout 8f17fecce7baa7aa218cd1e47e873fc05eef2f4a
git apply ..\DREAM_OS-for-android-Tvs\android-host\DreamOS-Webmote-host-v0.8.3.patch
```

Build with JDK 17 and Android SDK Platform 34:

```powershell
$env:JAVA_HOME = 'C:\path\to\jdk-17'
$env:ANDROID_HOME = "$env:LOCALAPPDATA\Android\Sdk"
$env:PATH = "$env:JAVA_HOME\bin;$env:PATH"
.\gradlew.bat assembleRelease
```

The APK is `app\build\outputs\apk\release\app-release.apk`. It uses the local Android debug key unless `SIGNING_PROPERTIES` points to a private signing configuration. For a durable release identity, create and keep your own signing key outside the public repository.

## Install and brightness access

Install over an existing copy only if the APK was signed by the same key; otherwise Android will refuse the update. A same-key in-place update preserves Webmote's paired devices and service settings:

```powershell
adb install -r app\build\outputs\apk\release\app-release.apk
```

Open Webmote on the TV and choose **Display brightness** to grant its Android special access, or use Android Settings → Apps → Special app access → Modify system settings. Moving the phone slider changes automatic brightness to manual brightness; restore automatic brightness from the TV's Display settings if desired. The permission can be revoked there too.

The iPhone app's HDMI shortcut only requests HDMI 1. On the TCL setup above, that is the PS5 input. The host uses Android TV input routing and TCL's TV app; other TV brands need a matching host route.
