# DREAM_OS for Android TVs

An open, reproducible Android TV makeover toolkit with the DreamOS Cinema launcher design. Build the same
dark-wallpaper home screen, liquid-glass dock, crisp app tiles, optional weather, and navigation sounds using
Codex or another coding agent.

The repository includes the TV makeover tools and profiles plus the `dreamos-cinema` template. It does not
include a device address, Wi-Fi details, personal weather location, or PC-installed development tools.

![DreamOS Cinema home-screen preview](templates/dreamos-cinema/preview-home.png)

It finds the TV on your network, backs it up, measures why it is slow, disables telemetry, ads and unused apps in
small verified batches, replaces the home screen with a light Apple-TV-style launcher built from a **template**,
can implement your own design from Figma to the pixel, and adds startup and navigation sounds. Nothing is rooted,
flashed or uninstalled: every change can be undone with one command.

Built on [cleanyourtv](https://github.com/Gathin23/cleanyourtv) (MIT), which provides the ADB tools, TV profiles,
and launcher source. DreamOS Cinema is an independently customized template layered over that launcher.

## Reproduce DreamOS Cinema with Codex

1. Install Git, Python 3, JDK 17+, Android SDK Platform 34 and Platform-Tools. Install FFmpeg if you plan to
   regenerate the navigation sound. On Windows, use Git Bash or WSL for the repository's `.sh` scripts.
2. Clone this repository and open its folder in Codex:

   ```bash
   git clone https://github.com/OWNER/DREAM_OS-for-android-Tvs.git
   cd DREAM_OS-for-android-Tvs
   ```

3. Ask Codex to read `AGENTS.md`, `README.md`, `templates/README.md`, and the `android-tv-makeover`,
   `android-tv-launcher`, and `android-tv-launcher-design` skills. Then ask it to run `scripts/doctor.sh` and
   build `dreamos-cinema` for your TV profile. A useful prompt is:

   > Read the repository instructions and launcher skills. Check my PC prerequisites, identify my exact TV
   > profile, and build the `dreamos-cinema` template for that profile. Keep every installed app and TV feature;
   > do not connect to or change the TV until I review the plan.

4. For a PC-only build, run `scripts/apply-template.sh dreamos-cinema --tv <profile-folder>`.
   The output is under `build/dreamos-cinema/launcher/`. To include optional weather for a city you choose,
   add `--set show_weather=true --set weather_city="City name"`. Weather sends that city to Open-Meteo for
   geocoding; it does not use device location. Weather is off by default.
5. PC builds do not touch the TV. For a first TV test that leaves the stock launcher enabled, set
   `STOCK_LAUNCHER=none` and `TV_HOST` before adding `--install`. This makes DreamOS the selected Home app while
   leaving the stock launcher package enabled. Review the profile and exact actions with Codex before connecting;
   use the generated checkout's `tools/restore.sh` to return Home to stock.

The default dock order is Netflix, YouTube, Prime Video, Max, Spotify, and an HDMI 1 shortcut labeled PlayStation
5. These app IDs are examples and vary by country and device. Override the dock with `--dock` to match your
installed apps. The template does not disable or uninstall any apps.

## iPhone remote app

The optional iOS app opens the Webmote page hosted by your TV in a full-screen view, adds stronger iPhone haptics, and
shows the TV name, current app and volume in a Live Activity. Remote 2.0 adds a brightness slider and a PlayStation HDMI 1 shortcut; the expanded Dynamic Island has one-step volume down and up buttons. Version 2.0.2 sends brightness changes while the slider moves, reflects mute state in the header, and uses the PlayStation PS mark with a shorter dock label. Version 2.0.3 restores the earlier Dynamic Island volume buttons. The companion host adds accessibility-focus and touch fallbacks for Settings and apps. The brightness and HDMI controls require the companion host update documented in [`android-host/README.md`](android-host/README.md). It includes a minimal matching app icon.

<p align="center"><img src="ios/releases/DreamOSRemote-v2.0-preview.png" alt="DreamOS Remote 2.0 iPhone simulator preview" width="320"></p>
On first launch, enter the Webmote address shown
on your TV and pair with its PIN. Your phone and TV must be on the same local network. The iOS app does not
install or host software on the TV. The brightness slider and HDMI 1 shortcut require the DreamOS Webmote host v0.8.3 update; brightness also requires allowing Webmote to modify system settings on the TV.

To build an unsigned IPA, push a change to this repository or manually run **Build unsigned iOS IPA** from the
GitHub Actions tab, then download the `DreamOSRemote-unsigned-IPA` artifact from the completed run. Sign the IPA
with your own Apple signing method before installing it. The build uses GitHub's macOS runner because Apple's
iOS SDK and Xcode are required. Dynamic Island presentation requires a compatible iPhone; Live Activities need
iOS 16.1 or newer. The checked-in IPA is the v2.0 baseline. The v2.0.1 unsigned IPA, Webmote host APK, and SHA-256 checksums are on the previous GitHub Release; later source builds are available from **Build unsigned iOS IPA** in the repository Actions tab. See [`ios/README.md`](ios/README.md) for signing details.

## What you need

- A computer on the same Wi-Fi as the TV with Python 3, git and ffmpeg (for sounds).
- To build the launcher: JDK 17 or newer and the Android SDK (platform 34). `scripts/doctor.sh` checks it all.
- On the TV: developer mode and USB debugging switched on (see the tutorial below; it takes two minutes).
- Works with Android TV and Google TV (TCL, Hitachi, Philips, Sony, Xiaomi, Hisense Android models, Onn,
  Chromecast with Google TV, Nvidia Shield...). Not with Samsung Tizen, LG webOS, Roku or recent Fire TV OS.

## Tutorial: switch on debugging on your TV

You do this once, with the TV remote. Nothing changes on the TV until the agent asks you to accept it.

**1. Unlock Developer options.** Open Settings (the gear icon, or the gear button on the remote) and go to the
"About" screen. Its place depends on the TV:

| Your TV | Where "About" is |
|---|---|
| Android TV (TCL, Hitachi, Philips, Sony, Xiaomi, Sharp, Nvidia Shield...) | Settings > Device Preferences > About |
| Google TV (newer Sony, TCL, Hisense, Chromecast with Google TV, Onn...) | Settings > System > About |
| Older Sony Bravia | Settings > Device Preferences > About (or Settings > About) |
| Xiaomi Mi Box / Mi TV with PatchWall | Settings > Device Preferences > About |

On that screen, highlight **Build** (on Google TV: **Android TV OS build**) and press **OK seven times**. A message
counts down and then says "You are now a developer!". If the TV asks for a PIN, it is the TV's parental-control
or account PIN.

**2. Switch on USB debugging.** Go back one screen. **Developer options** is now listed there (Device Preferences
on Android TV, System on Google TV). Open it and switch on **USB debugging**. If you also see **Network debugging**
or **ADB debugging**, switch that on too. Despite the name, this works over Wi-Fi: no cable needed.

**3. Find the TV's IP address** (the agent can usually find it on its own): Settings > Network & Internet >
your Wi-Fi network; the IP address is near the bottom, e.g. `192.168.1.23`. Make sure the computer is on the
same Wi-Fi network: some routers keep their 2.4 GHz and 5 GHz networks apart.

**4. Accept the computer.** When the agent connects, the TV shows "Allow USB debugging?". Tick
**"Always allow from this computer"**, then press **Allow**. A plain Allow only lasts one connection, and the
prompt would keep coming back.

**If port 5555 stays closed (some Google TV 12+ models):** in Developer options open **Wireless debugging**,
switch it on, choose **Pair device with pairing code**, and tell the agent the code and the two port numbers
shown. Wireless debugging switches itself off whenever the TV's Wi-Fi drops.

**When you are done:** Developer options > switch **USB debugging** (and Network/Wireless debugging) **off**, and
optionally "Revoke USB debugging authorisations". The agent will remind you: while debugging is on, anyone on
your Wi-Fi network could connect to the TV.

## Install for your agent

Clone it (`git clone https://github.com/OWNER/DREAM_OS-for-android-Tvs.git`), replacing `OWNER` with the account name that owns the public repository.

| Agent | How |
|---|---|
| Claude Code | `/plugin marketplace add paisanos-io/tv-makeover` then `/plugin install tv-makeover@tv-makeover-skills`, or copy `skills/*` into `~/.claude/skills/` |
| Codex | Open the repo folder in Codex (it reads `AGENTS.md`), or copy `skills/*` into `~/.codex/skills/` |
| Any other agent | Open the repo and point the agent at `AGENTS.md`; the skills are plain `SKILL.md` files |

Inside the skills, `<repo>` means the cloned repo and `<skill>` the skill's folder, so the scripts resolve the same
way for every agent.

## Use it

Ask in your own words, for example:

- "My TCL TV is slow and full of ads, make it look like an Apple TV"
- "Connect to my TV over Wi-Fi and tell me why YouTube stutters"
- "Put the DreamOS template on my Xiaomi with Netflix, YouTube, Disney+ and Max in the dock"
- "My TV is a 2017 box with 1 GB of RAM, make it as fast as possible"
- "Make the TV's home screen exactly like this Figma frame: <link>"
- "These three mp3s are the startup, move and select sounds"

| Skill | Does |
|---|---|
| `android-tv-makeover` | The whole flow, start to finish, including closing network ADB at the end |
| `android-tv-debloat` | Find and connect to the TV, back up, diagnose, debloat in batches, extreme performance mode |
| `android-tv-launcher` | Build, configure and install the launcher from a template; name, splash, dock, inputs |
| `android-tv-launcher-design` | Turn a design (Figma, mockup or brief) into a template, verify it to the pixel, measure its GPU cost |
| `android-tv-ui-sounds` | Generate, prepare and wire startup, focus-move and select sounds |

## What is in the repo

```text
AGENTS.md    instructions for any coding agent (CLAUDE.md imports it)
skills/      the five skills, with their scripts and references
templates/   looks for the home screen: dreamos, starter, extreme
tvs/         124 tested TV profiles (123 from cleanyourtv + Hitachi CDH-LE504KSMART20) and INDEX.md
scripts/     doctor, apply-template, extreme-performance, find-tv-profile, sync-tv-profiles, ...
```

### Templates and TV profiles

A **template** is how the home screen looks; a **TV profile** is what a given model needs (what is safe to
disable, its Live TV app, tiles to hide, firmware quirks). Any template works with any profile:

```bash
scripts/doctor.sh                                    # does this computer have what it needs?
scripts/find-tv-profile.sh tcl beyondtv android 11   # the closest tested TVs to yours
TV_HOST=192.168.x.x scripts/apply-template.sh dreamos --tv <profile> \
  --dock com.netflix.ninja,com.google.android.youtube.tv,com.disney.disneyplus,com.wbd.stream --install
```

| Template | Look |
|---|---|
| `dreamos-cinema` | Dark cinematic wallpaper, flat black tiles, liquid-glass dock, optional city weather, restrained transitions and directional sounds |
| `dreamos` | Photo wallpaper that blurs over the app grid, glass dock and settings button, Inter Tight, DreamOS boot splash and sounds |
| `starter` | cleanyourtv's stock look with every branding switch added but off: the base for your own design |
| `extreme` | For very old or weak TVs: the stock layout with every animation, effect, wallpaper and sound off |

Templates are drawn for a 1920x1080 frame and render the same on TVs that report a different screen density
(`design_width_dp`, verified by forcing 240 dpi on a 320 dpi TV). How to make one: `templates/README.md`.
How to add your TV: `tvs/README.md`.

### Extreme performance mode

For TVs with 1 GB of RAM or less, Mali-400/450-class GPUs or Android 7-9: the `extreme` template plus
`scripts/extreme-performance.sh`, which turns system animations off, keeps the heavy apps you choose from running
in the background (they still open normally) and trims caches. It records every value it changes, and `undo`
puts them back exactly. Run `status` and `--dry-run` first.

## Safety

Packages are disabled with `pm disable-user`, never uninstalled, in small batches with a screenshot and a check
after each. cleanyourtv's `tools/restore.sh` puts the TV back as it was. At the end the skills ask you to switch
network ADB off: while it is on, port 5555 is open to every device on your Wi-Fi.

## Measured on a real TV

Hitachi CDH-LE504KSMART20 (TCL BeyondTV, Android 11, Realtek RTD2851, Mali-470, 2 GB): the voice assistant was
using a third of a CPU core at idle (switching it off took idle CPU from 84% to 95% free); free memory after boot
went from ~530-600 MB to ~640-690 MB; the DreamOS home runs at 5-9 ms of CPU and ~13-16 ms of GPU per frame.
Debloating alone did not make apps faster; the launcher, voice and animation changes did.

## Credits and licences

- [cleanyourtv](https://github.com/Gathin23/cleanyourtv) (MIT, (c) 2026 Gathin): ADB tools, the TV lists in `tvs/`
  and the launcher. The `launcher.patch` files in `templates/` are derived from its code, under the same licence.
- Settings icon in DreamOS: [Lucide](https://lucide.dev) (ISC). Inter Tight: SIL Open Font License 1.1 (licence
  file next to it in `templates/dreamos/assets/`).
- DreamOS Cinema's forest wallpaper and navigation sounds were generated for this template. The starter's
  wallpaper and sounds were generated for this repository (MIT).
- Everything else: MIT (`LICENSE`).
