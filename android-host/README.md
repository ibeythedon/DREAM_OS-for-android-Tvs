# DreamOS TV companion host

The DreamOS iPhone remote talks to Webmote running on the TV. Host v0.8.0 adds the two TV-side features used by remote 2.0:

- A paired `POST /api/brightness` control (0–100%), gated by Android's **Modify system settings** access.
- A paired `POST /api/input` control for HDMI 1, which is the PlayStation 5 input on the documented TCL RT2851 setup.

It does not replace or disable the stock launcher or any TV package. The ready-to-use APK is published with the DreamOS Remote 2.0 GitHub release as `DreamOSWebmoteHost-v0.8.0.apk`.

## Build from source

The source patch is based on the MIT-licensed [Webmote](https://github.com/maxhayim/webmote) commit `8f17fecce7baa7aa218cd1e47e873fc05eef2f4a`. It includes the DreamOS Webmote host customizations and the v0.8.0 routes. Apply it to that base:

```powershell
git clone https://github.com/maxhayim/webmote.git webmote
cd webmote
git checkout 8f17fecce7baa7aa218cd1e47e873fc05eef2f4a
git apply ..\DREAM_OS-for-android-Tvs\android-host\DreamOS-Webmote-host-v0.8.0.patch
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
