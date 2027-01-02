# Sidekick

Use your phone and computer as one: send files both ways, control one device
from another (touchpad, keyboard, shortcuts), and connect over Bluetooth
when there's no shared Wi-Fi. Everything is encrypted.

One Flutter app for **Windows, macOS, Linux, Android and iOS** (`app/`).
The website (**https://getsidekick.app**, the official domain: use it
wherever an address is shown) lives in the **private** repo
`dankordigital/sidekick-site` since 15 Nov 2026 (the owner's call: its PHP
and admin panel mustn't be public). Never put website PHP, the admin
panel's name or how the site works back into this public repo. `website/`
here only holds the logo art the icon tools use.

**Every change must work on all four platforms.**

## Keeping this file up to date

`HISTORY.md` is the running record of what's been done (newest first), for
picking up after `/clear`: update it when something notable is done.

**Every release adds an entry to `VERSIONS.md`** (newest first) with its
biggest features and fixes (see [Releasing](#releasing)). It's a separate
file so it isn't loaded into every session (the owner's call, to save
tokens): read it only when releasing or when asked what changed in a
release. Keep this file for how things work now, not for history.

## The owner's commands

Made by the owner on 31 Dec 2026, in `.claude/skills/`. When a message
starts with one of these, follow its file, even if the command itself
wasn't loaded:

- `/advertisement [idea]`: a video ad; ask for the voiceover when needed.
- `/post X`, `/post Instagram` or `/post Reddit`: pictures and a caption, or
  a text post that fits one subreddit's rules.
- `/safetycheck website|app|all`: find and fix holes and bugs.
- `/newversion …` or `/update …`: build and release those changes.
- `/make …`: make anything described (a picture, poster, page…) and send it.
- `/help …` or `/ask …`: answer a question; look things up, change nothing.
  (Some Claude apps open their own help for `/help`: `/ask` always works.)

## Layout

- `app/lib/app_state.dart`: the app's state (paired and nearby devices,
  transfers, settings), and sending and receiving.
- `app/lib/core/`: platform-independent logic, unit-tested.
  - `server.dart`: HTTPS server on port 53318 (the same handler also serves
    Bluetooth). Pairing, files, transfer offers and tickets, input.
  - `client.dart`: `PeerClient`, over HTTPS (pinned certificate) or Bluetooth.
  - `crypto.dart`: identity certificates, SPAKE2 pairing, AES-GCM sealing,
    security codes.
  - `pairing_qr.dart`: what pairing QR codes say. `sidekick://pair?…` (an
    invite: id, name, addresses, port, certificate fingerprint, one-time
    secret) and `sidekick://pin?id=&c=` (the 6-digit code as a QR).
  - `ble_protocol.dart`: Bluetooth message framing, chunking, sealing, and
    the request dispatcher.
  - `bluetooth.dart`: `BluetoothService` (scan, identify, links,
    candidates, the pairing search).
  - `ble_backend.dart`: the radio behind it. `AppleBleBackend` talks over
    channels to `SidekickBLE.swift` (CoreBluetooth). `PluginBleBackend` uses
    the `bluetooth_low_energy` plugin on Android and Windows.
- `app/lib/ui/`: screens. `transfer_screens.dart` holds the sender's full
  screen and the receiver's Accept/Decline card.
  - `qr_pairing.dart`: pairing by QR code (Connect device → QR code).
    Every device can show its code; only iPhone and Android scan
    (`mobile_scanner`). Mac and Windows never offer scanning (the owner's
    call: their cameras can't scan another screen); they show codes and
    type the 6 digits. **One QR code for everything** (the owner's call):
    every QR Sidekick shows is the same invite (`sidekick://pair?…`), on
    Connect device → QR code and next to the 6 digits (when the other
    device is a phone); scanning it pairs on its own, from either
    scanner. `sidekick://pin` is only still read, from older releases.
  - `corner_popup.dart`: the small window in the bottom-right corner on
    Windows and Mac (380×172) when a request arrives while Sidekick is in
    the tray: Accept / Decline, then a progress bar; it closes by itself
    as soon as the files are in, or at once on Decline. Animated: the
    window rises into its corner (Mac: native fade in `showPopup`, fade
    out in `hidePopup`; Windows: a few `setPosition` steps), the contents
    cascade in, rings ripple from the device badge, a countdown runs along
    the top, a ring fills while receiving, a check pops in, and the
    contents fade out (`CornerPopup.exit`) before `onDone`. Reduced motion
    turns all of it off.
  - `startup.dart`: the intro, **only on the very first launch** (before
    setup; the owner's call), and `LoadingApp`, the loading screen (logo and
    a moving bar) shown while Sidekick starts. The app isn't built under the
    intro, so nothing can be tapped through it. In-app waits use `Loading`
    (widgets.dart: a moving bar, shown after 250 ms so quick loads don't
    flash it).
  - **Flat look** (the owner's call: "less vibecoded"): no decorative
    gradients or glows (solid theme colors; the glass theme's backdrop is
    the exception).
  - **Motion comes into focus** (5.0, the owner's call): `Entrance`
    also blurs in (8 → 0); `ui/motion.dart` `ScrollBlur` blurs, fades and
    shrinks a row near a list's edge when there's more to scroll that way
    (sending files, Chat, Devices; measured after layout), `RollingNumber`
    rolls changed digits with a vertical blur (the sending percent). Both
    keep the same widget tree (`ImageFiltered.enabled`) so children keep
    their state. Reduced motion: off.
  - Motion is Apple-like (2.17.1): Apple's push between pages on every
    platform (`CupertinoPageTransitionsBuilder`, from `cupertino_ui`), tabs
    switch at once with a quick fade-in, and `Entrance` fades in rising a
    few pixels with a long ease-out (`easeOutQuint`, 320 ms).
  - **Every size** (3.0.5): `usePhoneLayout(context)` (a phone OS under
    700 points wide) picks sheets over dialogs; tablets get the computer's
    layout, like the shell. Rows that put a button beside text stack it
    underneath when big text leaves no room (device cards, Quick save).
    Tap areas on phones are at least 48 points. Text is at least 4.5:1 in
    the theme (`test/contrast_test.dart`). Text scaling is kept within
    90–130 % and text sits in the middle of its line (4.0.1, the owner:
    elements never too big or small, centred with their text; headings like
    "Needs you" stay on the left). main.dart rebuilds the app only when
    its look changes (`_RebuildOn`), not on every state change (ten a
    second during a transfer): screens listen to the state themselves, so
    a new screen must too (`ListenableBuilder`).
  - `widgets.dart` has the shared pieces: `PageFrame`, `SectionLabel` (with
    an icon), `IconTile` (tinted icon square for rows), `StatusPill`,
    `Entrance` (fade/slide-in cascade), `Radar` (searching), `GradientBadge`.
- **Languages** (the owner's call, 18 Dec 2026: "all possible languages,
  automatically by the system's language"): every text people see is
  English in the code, wrapped in `tr('Send to {name}', {'name': n})`, or
  `trn(count, '{n} file', '{n} files')` when it counts (`core/i18n.dart`,
  pure Dart: core code and tests use it; nothing loaded = English). The
  English is the key into `app/assets/l10n/<code>.json` (20 languages: ar cs
  de es fr hi id it ja ko nl pl pt ru sv tr uk vi zh zh_Hant; plurals by CLDR
  category, `one`/`few`/`many`/`other`…). `platform/language.dart`
  `Language.load()` (first thing in `main`) uses Settings → Language
  (`Language.chosen`, pref `language`: a code or '' for the system's; the
  picker lists each language in its own words, `Language.names`), else
  the first of the system's languages Sidekick speaks (`pickLanguage`:
  English first means English; zh-TW/HK → zh_Hant), and follows changes
  (the app is rebuilt in it; the shell keeps its tab, so you stay in
  Settings). **The device's language always wins** (25 Dec 2026, the
  owner's call): when it changes, a language picked in Settings is dropped
  and the app follows the device again (`_Watcher`; only a different pick
  counts, since Android re-sends the list on every rotation);
  `Language.available` must list exactly the files (`test/i18n_test.dart`
  checks that, placeholders and plural forms). Material's own words and
  right-to-left (Arabic) come from Sidekick's delegates there. **A new text
  goes through `tr`/`trn`** (never `'$e'`, never a sentence glued from
  pieces: one key per sentence, `{placeholders}` for what changes); add its
  translations with `python3 tool/i18n.py --todo pl` / `--add pl FILE`
  (`python3 tool/i18n.py` lists what each language lacks; a missing one
  shows English). Wire words (server answers, `has('…')` in errors.dart,
  prefs keys) stay English. Native words: Android's notification channels
  and buttons and the iPhone's Accept/Decline read `l10n.*` from the app's
  preferences (written by `Language.load`), the home-screen widgets get
  theirs in their data (`labels`). The OS lists: `CFBundleLocalizations`
  (iOS, macOS Info.plist) and `res/xml/locales_config.xml` (Android 13+
  per-app language) name the same languages; keep all three in step when
  adding one. The bundled Inter is Latin only: Vietnamese uses the system's
  font (`app_theme.dart`), other scripts fall back per letter. CI also runs
  `sizes_test` in German (`--dart-define=SIDEKICK_LANG=de`, pictures in
  `build/screenshots/sizes-de/`). **The Windows installer** speaks the same
  21: `windows/installer/L.cs` (`L.T("…")`, `{0}` for what changes; Windows'
  display language, `--lang xx`, or the picker at the top left of its first
  page, passed on to the elevated copy), tables in
  `windows/installer/l10n/*.json`, made into the committed `Strings.g.cs`
  by `python3 tool/installer_i18n.py` (run it after changing an installer
  text; `--todo` lists gaps). CI's installer pages include `de-`, `ja-` and
  `ar-` renders. Its privacy page stays English (privacy.txt).
- `app/lib/platform/`: per-OS glue (input, files, device names,
  secret storage, hotspot, and the sounds in `sound.dart`: PlaySound on
  Windows, `playSound` on the `sidekick/macos`, `sidekick/ios` and
  `sidekick/android` channels). Mac and iPhone use AVAudioPlayer, Android
  MediaPlayer, all on the media volume and held until they finish (not
  iPhone system sounds: muted by the silent switch). The WAV is copied to
  the temp folder first; on the Mac that's `~/Library/Caches/<app id>`,
  which must be created (it wasn't, and the Mac never played a sound).
  The sounds are the owner's own recordings in `app/tool/sounds/` (MP3),
  turned into `app/assets/sounds/*.wav` by `app/tool/prepare_sounds.py`
  (WAV: Windows PlaySound can't play MP3; silence
  trimmed, soft fades, equal loudness). `appstartupchime` → startup.wav
  (launch), `newfilesendrequest` → request.wav (Accept/Decline card
  appears), `filerequest_accept` → accept.wav and `filerequest_deny` →
  decline.wav (on both devices: the one tapping and the sender getting the
  answer). One switch for all of them: Settings → Sound ("Play sounds";
  `AppState.sound`, pref `sound`). Don't synthesize
  replacements.
- `platform/desktop_window.dart` (Windows, Mac; `window_manager`,
  `tray_manager` 0.5.x: 0.6+ is a native-library rewrite): closing the
  window hides it to the tray / menu bar (Open, Quit). On the Mac the
  close is caught at every step, because 2.6.6 and 2.7.0 still quit on the
  red button: `MainFlutterWindow` (`performClose` and `close` →
  `hideToMenuBar`), window_manager's prevent-close (`onWindowClose` →
  `hideToMenuBar`), and `AppDelegate` never quits after the last window
  while `keepInMenuBar` is on. It's set at start, before the tray icon (the
  Dock icon always brings the window back). Only Quit Sidekick or ⌘Q quits.
  Sidekick stays in the Dock with its dot (the owner's call). The pop-up is shown with `orderFrontRegardless`
  (no focus taken), the window's minimum size lifted while it's up. A
  request then shows [CornerPopup] instead of the app (main.dart `_withCornerPopup`),
  the window put back afterwards. While hidden, animations are paused.
  **Never call `setSkipTaskbar`** (or anything else using the plugin's
  taskbar object) on Windows: it's only created in `waitUntilReadyToShow`,
  so it's a null pointer and the app crashes (2.6.2 crashed this way when a
  request arrived in the tray).
  Tray icons: `assets/tray/` and Android's `ic_stat_sidekick`, from
  `make_icons.py` (`tray()`).
  **The tray panel** (`ui/tray_panel.dart`, the owner's idea: like
  CleanMyMac's): a click on the tray / menu-bar icon while Sidekick is in
  the tray turns the same window into a 380×640 panel by the icon
  (`togglePanel`; Mac under the menu bar at the icon, Windows above the
  taskbar's corner), in the 4.0 look since 4.0.3 (#121212 page, #1c1c1c
  panels, device tiles in their colours, Lucide icons, Open Sidekick as a white pill): "Sidekick: Ready", encrypted / ready to receive and
  the network, the last file received (Show), every
  paired device with Send / Ping, a "Did you know?" tip, and
  Open Sidekick / Settings / Quit. It takes the focus and closes when it
  loses it (`onWindowBlur`; not while its file picker is open,
  `holdPanel`). With the main window open, the icon just brings it
  forward; right-click shows the menu. Closing the panel is one shared
  `_closingPanel` future: hiding it takes the focus, and that blur used to
  start a second close that hid the window right after Open Sidekick
  showed it (2.17.1: "opens and closes"). A request arriving takes over the
  window as the corner pop-up. Rendered by `tool/screenshots_test.dart`
  (`tray-panel.png`).
- **Auto-load** (`platform/autoload.dart`, Settings → "Open when you log
  in", Windows and Mac, on by
  default; the owner's call): starts at login, straight to the tray.
  Windows: a `Run` registry value with `--hidden` (the runner then never
  shows the window; it also allows one Sidekick at a time, bringing the
  running one back instead of starting a second, which would confuse
  paired devices). Mac: a LaunchAgent with `SIDEKICK_HIDDEN=1` (hides to
  the menu bar). No splash or startup chime then. Rewritten every start
  while on, so it follows the app.
- `platform/notifications.dart` (phones): a request while Sidekick isn't on
  screen becomes a notification with Accept / Decline (`notifyOffer`;
  the buttons come back as `offerAction`). Android: `Notifications.kt`
  (also the progress and "Received"), `OfferActionReceiver`, and
  `SidekickService`, a foreground service (connectedDevice, stopWithTask)
  with a small "Ready to receive" notification; Back on the last screen
  sends Sidekick to the background instead of closing it. iPhone:
  `OfferNotifier` in AppDelegate.swift (only while it runs in the
  background; iOS stops apps that are swiped away). The in-app card follows
  answers given there.
- The "open" button (folder icon) on received files and on the
  "Received" snackbar: Explorer/Finder on computers; on phones the Files
  app at the folder (`openFolder`: iPhone `shareddocuments://`, Android
  DocumentsContract, Download/Sidekick), or Photos / the gallery for photos
  and videos (`openGallery`; Android returns the MediaStore uri from
  `saveToGallery`).
- Screens close themselves with `closeRoute` (their own route, never
  "whatever's on top": that closed the wrong thing and left the sending
  screen's Close button dead).
- Photos and videos a phone receives (sent to it, or downloaded from the
  other device's files) go straight to Photos / the gallery, automatically,
  like AirDrop (the owner's call: no switch). `platform/gallery.dart` picks
  which files (`Gallery.kindOf`) and calls `saveToGallery` on
  `sidekick/ios` (`PhotosSaver`: add-only access, the file is moved in) and
  `sidekick/android` (MediaStore, Pictures/Sidekick and Movies/Sidekick,
  on a worker thread; the original is deleted after). Files a computer
  copies into a folder it browsed to stay there (`FileReceived.
  toReceiveFolder`). If saving fails, the file stays in the receive folder
  and the notice says why.
  A photo's line in Chat then opens it there (`HistoryItem.gallery`; its old
  path is gone, and opening that landed in the Files app until 5.1.4).
- **Any maker's gallery** (5.1.4, `Galleries.kt`; the owner's Nothing Phone):
  few of them declare CATEGORY_APP_GALLERY, so Sidekick asks which apps can
  show a photo and takes the user's default, else the maker's own (a system
  app that isn't Google's and is named like a gallery), else a list of known
  ones (also in the manifest's `<queries>`: keep the two the same), never the
  Files app (nor Files by Google, which plays videos and had taken the
  owner's .mp4s: a video opens in the photos' gallery when that plays it). Picking photos to send uses Android's photo picker (`pickMedia`,
  `Gallery.pick`), not file_picker, which opens Files for photos + videos.
- Native code:
  - `app/ios/Runner/SidekickBLE.swift` and `app/macos/Runner/SidekickBLE.swift`
    must stay **identical** (copy one to the other after any edit).
  - `AppDelegate.swift` (iOS) and `MainFlutterWindow.swift` (macOS) register
    the channels.
  - The Windows runner compiles C++ with `/W4 /WX`.
- `app/macos/packaging/`: the .dmg background (1x and 2x, drawn by
  `app/tool/make_dmg_background.py` in Sidekick's own colours (the
  #121212 page): the owner's header, one long mid-grey rounded shelf behind
  both icons (mid grey so Finder's black (light mode) and
  white (dark mode) names both read), a thin arrow, the first-launch hint,
  and the real app on a laptop and a phone (`design/dmg/screen-*.png`)
  rising from the bottom; icon spots must match build.yml's create-dmg), and `pkg/`: the
  .pkg installer's welcome page and corner icon (glass "sk", 1x and 2x).
  Macs get both: the .dmg (drag to Applications) and the .pkg (installs
  into /Applications). CI builds the .pkg with pkgbuild/productbuild.
- Privacy policy: `app/packaging/privacy.txt` (the Windows installer's
  "Privacy policy" page, installed as `Privacy.txt`, and the .pkg's second
  page) and the website's `privacy.html` (in the private site repo). Keep
  the two saying the same thing, and true: no account, no servers, no
  analytics; what's stored on the device; what's announced to nearby
  devices; every permission and why.
- Logos (`website/`): `2.png` is the wide wordmark, used **only on the
  website** (white, trimmed: `website/wordmark.png`; the "sk" in white:
  `sk-mark.png`). **The website's icon is the new "sk" Dusk**
  (`design/logo-sk/8-dusk.png` → `website/icon-64.png` tab icon,
  `icon-192.png`, `icon-512.png`, `icon-apple.png` full-bleed home-screen
  icon), next to the wordmark and in the demo's Dock and window; the old
  glass `favicon.png` / `apple-touch-icon.png` stay for the welcome email.
  **The app's icons are the "sk" icons in `design/logo-sk/`** (Ink the
  app's own; see App icon below); `3.png` is still the "sk" monogram for
  the logo inside the app (`app/assets/logo/logo.png`) and the tray icons.
  `app/tool/make_icons.py` regenerates all of them (run it from the repo
  root after changing either). Mac and iPhone also get `Runner/AppIcon.icon`
  (Icon Composer, what macOS/iOS 26+ show): the Ink art as one plain
  layer, the system rounds it.
- Mac: the file picker (`file_picker`) needs the
  `files.user-selected.read-write` entitlement and `prepareFilePicker()`
  (skips its sandbox check), or Send files silently does nothing.
- **The Windows installer is Sidekick's own** (3.0.1, the owner's call:
  no Inno Setup; Macs keep the .dmg/.pkg): `app/windows/installer/`, C#
  WinForms on .NET Framework 4.8 (in every Windows 10/11), one hand-drawn
  window in Sidekick's look, light/dark following Windows (`SetupForm`:
  Welcome with what it does, desktop-shortcut tick, folder + Change,
  Install / Update, Privacy policy page; Installing with a bar; Done with
  Open Sidekick; Failed with the reason and Try again). It opens without a
  prompt and asks for admin only on Install, by starting itself again
  elevated in the same spot (`--go --pos`). `Steps`: stops a running
  Sidekick, unpacks the zipped app (an embedded `payload.zip`) next to the
  old folder and swaps it in, Start menu shortcut with the AUMID
  `Sidekick.Sidekick` (`Shortcuts`, COM) and an optional desktop one, the
  two firewall rules (as before), Settings → Apps entry
  (`…\Uninstall\Sidekick`; removes the old Inno entry `{8F3C…}_is1`).
  Folder: `C:\Program Files\Sidekick`, always a folder of its own (never
  one with other things in it). The same program built without the
  payload is `Uninstall Sidekick.exe` in the app's folder (stops Sidekick,
  shortcuts, firewall rules, the Auto-load `Run` value, the Apps entry,
  with "Also forget paired devices and settings" (on; `--keep-settings`
  turns it off) `%APPDATA%\Sidekick`, as the privacy policy promises,
  then the folder once it has quit). The privacy page reflows
  privacy.txt's 80-column lines (`Reflow`). `/S` installs or removes silently;
  `--screenshots dir` renders every page; `%TEMP%\SidekickSetup.log`
  says what happened. CI builds both, installs, updates and uninstalls
  silently on the runner and checks every step, and uploads the pages as
  the `installer-pages` artifact. C# can't be compiled here: CI is the
  check.
- **Linux** (4.0.1, the owner's call: "almost any device with UI, Arch,
  Ubuntu, any"): `app/linux/` (Flutter's runner, app id
  `dev.sidekick.sidekick`), glue in `platform/linux.dart` (`LinuxDesktop`:
  `xdg-open`, `notify-send`, `paplay`/`aplay`, autostart in
  `~/.config/autostart`; `LinuxInputInjector`: remote control through
  `xdotool` (X11 / XWayland) or else `ydotool` (Wayland, with `ydotoold`)).
  The tray (`tray_linux.png`, white) and window icon come from
  `data/flutter_assets` next to the binary. `packaging/linux/package.sh V`
  (after `flutter build linux`) makes `Sidekick-V-linux-x64|arm64` as an
  AppImage (any distribution), `.deb`, `.rpm` (`sidekick.spec`), `.tar.gz`
  and a `PKGBUILD` for Arch (installs the release's .tar.gz);
  `SKIP_APPIMAGE=1` for a quick local check. CI's `linux` job is a matrix
  (ubuntu-22.04 x64, ubuntu-22.04-arm arm64; arm64 may fail without
  blocking a release). Bluetooth isn't offered on Linux.
- **Command line** (5.2.0; asked for on TikTok): `app/bin/sidekick.dart` and
  `lib/cli/` (`cli.dart` the commands, `store.dart` its key and pairings,
  `network.dart` the sweep and announcements). Pure Dart: **nothing in
  `core/` that it uses (client, server, crypto, trust, models, discovery) nor
  `platform/files.dart` may import Flutter** (`core/direct_link.dart` and
  `core/input.dart` hold the shared types for that reason). It's a device of
  its own ("vm (terminal)"), with its own identity in `~/.config/sidekick-cli`
  (Mac `~/Library/Application Support/Sidekick CLI`, Windows `%APPDATA%\Sidekick
  CLI`), which the app's Browse files refuses, and its own port 53319, so it
  runs beside the app. It shares no files and takes no input; text from
  others is printed without control characters (`printable`). English only.
  Built by `tool/build_cli.sh V` (`dart build cli`; `dart compile` refuses the
  app's build hooks). Linux packages carry it as `sidekick-cli`, and
  `packaging/linux/sidekick-command` (`/usr/bin/sidekick`, the AppImage's
  AppRun) picks: no arguments the app, a command the command line. CI's `cli`
  job makes the Mac and Windows files. Tests: `test/cli_test.dart`.
- **Updates** (5.1, the owner's call: automatic): `core/updates.dart`
  (`Release`, which file each install takes; tested) and
  `platform/updater.dart` (GitHub's `releases/latest`, download, install:
  Windows `SidekickSetup /S --launch [--no-desktop]` (`--launch` is the
  installer's, 5.1); Mac swaps Sidekick.app from the .dmg after quitting
  (or opens the .dmg when it can't write there); Linux replaces the
  AppImage; Android `installUpdate` → `Updates.kt` (PackageInstaller,
  `REQUEST_INSTALL_PACKAGES`; Android asks); iPhone only says so).
  `AppState.checkForUpdates`: 1 min after start, then every 6 h; never
  while busy (`_busyForUpdate`). Settings → Updates (pref `autoUpdate`,
  on). The privacy policies say it asks GitHub.
- **Computers get a desktop layout** (5.1, the owner's call: "not like a
  big mobile app"): `ui/desktop_sidebar.dart` `DesktopSidebar` (232 wide:
  sections, paired devices, status) on Windows, Mac and Linux, content
  text at 90 %, `KPill` 36/30 tall there. Tablets keep `SideRail`. The
  window opens at 1120 × 840 (4:3: runner main.cpp, my_application.cc,
  MainMenu.xib).
- `.github/workflows/build.yml`: CI and releases.

## Conventions

- Flutter is at `/home/user/tools/flutter/bin`. The UI library is
  `material_ui`.
- Format with `dart format -l 120`. Before pushing, `flutter analyze` must
  report no issues and `flutter test` must pass.
- Screenshots without a device:
  - `flutter test tool/screenshots_test.dart` renders the tabs.
  - `flutter test tool/transfer_shots_test.dart` renders the send and
    receive screens.
  - The first also renders the startup animation as `startup-NN.png`
    frames (50 ms apart).
  - `flutter test tool/qr_shots_test.dart --plain-name mac` (then
    `iphone`, with `SIDEKICK_CAMERA=` a picture for the camera) renders the
    QR pairing screens at 2x/3x for ads; `SIDEKICK_FONTS=` a folder of
    Inter TTFs stands in for San Francisco.
  - `flutter test tool/ad_frames_test.dart` renders the startup animation,
    an iPhone sending and the Mac's Accept card as 30 fps frames
    (`build/ad/<scene>/NNN.png`) for video ads. `SIDEKICK_THEME=mono`
    renders both tools in the Monochrome theme. `SIDEKICK_DPR=4` renders
    the Mac scene at 4x (`receive@4x`), sharp enough to zoom into in 4K.
    `--plain-name "remote iphone"`, then `"remote mac"` (run separately,
    or the iPhone shows up in the Mac's Nearby list), saves stills of a
    paired iPhone's Remote tab and the Mac's Devices tab, paired with a
    real loopback stand-in.
  - `flutter test tool/sizes_test.dart` opens every tab at phone
    (360×740, 430×932), tablet (820×1180 both ways) and computer
    (1280×800, 1920×1080) sizes, at 100 % and 150 % text, and fails on any
    "overflowed" (pictures in `build/screenshots/sizes/`). ~40 s each, so it
    fits the very_good_cli MCP test tool's 60 s limit; the full
    `screenshots_test.dart` doesn't (in a session where a plugin blocks
    `flutter test` in the shell, it can't run here: CI or a computer).
  - **CI renders the screens on every push** (the `test` job also runs
    sizes_test, screenshots_test and transfer_shots_test) and keeps them on
    a hidden ref: `git fetch origin refs/ci/app-screens:refs/ci/app-screens`
    then `git archive refs/ci/app-screens | tar -x -C <dir>`. That's how to
    see the app (and compare it with `design/figma/prototype/`) when tests
    can't run in the session.
  - Output goes to `build/screenshots/`.
- Swift can't be compiled here. CI (`ios` and `macos` jobs) is the check.
- Bluetooth:
  - **Off by default** (the owner's call): Settings → Bluetooth turns it
    on (`AppState.bluetoothOn`, pref `bluetooth`); until then Sidekick
    never starts the radio, so no permission prompt at start. Picking
    Bluetooth in Connect device asks to turn it on.
  - **Wi-Fi first** (the owner's call): while this device is on Wi-Fi
    (`lanAddresses`: private ranges on real Wi-Fi/Ethernet interfaces,
    not mobile data, VPNs or virtual adapters) Bluetooth is never used,
    unless the other device says it isn't on Wi-Fi (`DeviceInfo.wifi`,
    sent over Bluetooth). "Not on Wi-Fi" needs two checks in a row. On
    Wi-Fi, Bluetooth scans once a minute at most. Once Wi-Fi reaches a
    device, Sidekick hangs up its own Bluetooth connection to it after 15 s
    idle (`_hangUpBluetoothWhereWifiWorks`, `BluetoothService.closeLink`):
    only that one; the radio and other devices (headphones…) are untouched.
  - **Sidekick isn't a Bluetooth app** (the owner's call): the Devices
    page's entries say "Connect" with a link icon and open every way to
    connect, Wi-Fi first (`showConnectOptions`, `_connectWays`: a dialog on
    computers, a scrolling sheet on phones); Bluetooth is the last choice.
  - Writes are always one packet (MTU minus 3), never long writes.
  - Files go over Bluetooth in 32 KB sealed parts (`/v1/fs/upload/part`),
    each retried if it arrives damaged ("Message failed authentication"),
    never as one giant message: one bad packet in a multi-MB message used
    to fail the whole file. Older receivers get the whole file (fallback).
  - Message ids start at a random number per client, so two clients on one
    connection never mix their chunks.
  - Sealed messages carry `kid` (a short fingerprint of the pairing key).
    A mismatch is refused as "Pairing keys don't match" and the app shows
    "Pair again"; a failed decrypt with the same key means a damaged packet.
    Every refusal is written to the receiver's Bluetooth log.
- **Direct Wi-Fi for every other pair** (`platform/hotspot.dart`
  `DirectLink`, the owner's call: "make it work for everything"): one
  device opens a small network and the other joins. Opens: Android
  (local-only hotspot), Windows (Wi-Fi Direct "legacy" network through
  PowerShell's WinRT, `-EncodedCommand`; no native code). Joins: Android
  10+ (`WifiNetworkSpecifier`, asks once; `bindProcessToNetwork` so Dart's
  sockets use it), Windows (netsh), Mac (networksetup), iPhone
  (`NEHotspotConfiguration`, needs `Runner.entitlements`' Hotspot
  Configuration, which only signed builds have; otherwise `JoinByHand`:
  the iPhone shows the name and password to join in Settings,
  `ui/direct_wifi.dart`). `directLinkHost` decides who opens it (Android,
  then Windows; two of a kind: the smaller id), tested in
  `test/direct_link_test.dart`. How the two find each other:
  - Bluetooth (the doorbell): a paired device seen over Bluetooth but on no
    shared network is `viaDirectLinkOnly`; sending or Remote sets up the
    link first, even when both are on (different) Wi-Fi networks:
    Bluetooth then never carries the files. Bluetooth is still off by
    default; an unreachable device's card offers "Find nearby", which asks
    to turn it on (`askToTurnOnBluetooth`).
  - A QR code: with no Wi-Fi, an Android phone or PC showing its code opens
    its network first and puts it in the code (`ws`, `wk`, `wt`); the
    scanning phone joins it and pairs (`_reachInviteNetwork`).
  Over Bluetooth (both off Wi-Fi), transfers over 1 MB switch to the link.
- **Direct Wi-Fi between iPhones and Macs** (no router, no Bluetooth):
  Apple's peer-to-peer Wi-Fi (AWDL, AirDrop's link), through the Network
  framework (`includePeerToPeer`). `SidekickP2P.swift` (identical in
  ios/Runner and macos/Runner, like SidekickBLE) advertises
  `_sidekick-p2p._tcp` named after the device id and hands each incoming
  connection to the device's own server on 127.0.0.1; `connect` gives a
  127.0.0.1 port that leads to another device. Sidekick's HTTPS (pinned
  certificate) goes through untouched. Dart: `platform/apple_p2p.dart`;
  `AppState` (`_checkP2p`, `viaDirectWifi`, `clientFor`) uses it only when
  the device isn't on the same network (`_onLan`). Looking for devices
  costs Wi-Fi time, so on Wi-Fi it looks 10 s a minute while a paired
  iPhone/Mac is away, and stays on only while one is reached, while
  pairing (QR code: `_reachInviteDirect`), or with no Wi-Fi at all. The
  server never records 127.0.0.1 as a device's address (`_remoteAddress`).
  Both Info.plists list the service in `NSBonjourServices`.
- **Finding devices on Wi-Fi** (4.0.2): UDP multicast/broadcast
  announcements (`core/discovery.dart`) plus a sweep of every address on
  the Wi-Fi's /24 (`AppState.scanNetwork`, real Wi-Fi/Ethernet only via
  `lanAddresses`) 4 s after start, every 45 s while something isn't found
  (30 s on iPhones), and on every network change: many routers drop
  multicast. Android's multicast lock is held by the app
  (`KeepRunning.kt` `Discovery.lock`, answered with or without a screen),
  never released with the screen.
- Pairing is SPAKE2 with either the 6-digit code or a QR invite's secret
  (`PairingInvite`: 5 minutes, one device, closed with the dialog). The
  scanner only talks to the address that presents the QR code's
  certificate fingerprint, and falls back to Bluetooth. Camera: iOS
  `NSCameraUsageDescription`; Android's permission comes from the plugin.
  The Mac has no camera permission (it never scans).
- **Live Activities** (iPhone, iOS 16.2+): a transfer's progress on the
  Lock Screen and in the Dynamic Island, for files coming in (once
  accepted) and going out with Send (`platform/live_activity.dart`
  `LiveTransfers`, at most one update a second; ends with Received / Sent /
  Declined…, gone 4 s later). Native: `LiveTransfers` in AppDelegate.swift
  (`liveStart`, `liveUpdate`, `liveEnd`); `Runner/TransferActivity.swift`
  (the attributes) is compiled into both the app and the **SidekickLive**
  widget extension (`ios/SidekickLive/`, its own target in the Xcode
  project, embedded by "Embed Foundation Extensions", which must stay
  before "Thin Binary"; bundle id `dev.sidekick.sidekick.LiveActivity`,
  which the TestFlight job renames along with the app's).
  `NSSupportsLiveActivities` is on in Info.plist. When adding objects to
  the .pbxproj by hand, use IDs nothing else has (2.7.0's first push reused
  the app icon's and Xcode called the project damaged).
- **Verification codes only** (4.0, the owner's call; Android only: iOS
  lets no app see others' notifications; Settings → "Send verification
  codes to computers · Only the code, never the message", pref
  `relayNotifications`, off by default): `NotificationRelay`
  (PhoneRelay.kt, a NotificationListenerService the user allows in
  Notification access) skips ongoing, private, summary and system ones and
  calls Dart on `sidekick/phone`; `AppState._relayNotification` passes on
  only a one-time code (`verificationCode` in core/history.dart: 4–8 digits
  next to a code word; tested) with the app's name to paired computers in
  reach (`/v1/notification` {app, title '', text = code, code}), never the
  message. The computer drops anything without a code (older phones send
  whole messages), puts "Verification code from Messages on Pixel 9:
  482913" in that phone's Chat (Copy code) and shows a notification "Code
  482913" (`platform/desktop_notify.dart`: Notification Center or a Windows
  toast under the AUMID `Sidekick.Sidekick`, which the installer's Start
  menu shortcut carries).
- **Screenshots to computers** (2.15.0, phones; Settings → Send screenshots
  to computers, pref `sendScreenshots`, off by default): Android's
  `ScreenshotWatcher` (MediaStore observer, READ_MEDIA_IMAGES) and the
  iPhone's `ScreenshotWatcher` in AppDelegate.swift (PHPhotoLibrary change
  observer, full read access; "Limited" never sees new ones; only while
  Sidekick runs) copy each new screenshot to a temp file and call
  `screenshot` on `sidekick/phone`; it goes over Wi-Fi only to
  `/v1/screenshot` (no Accept; straight into the receive folder,
  `FileReceived.screenshot`), and the computer shows a notification.
- **No shared clipboard and no Screen Mirroring** (removed in 2.15.0, the
  owner's call: mirroring was too laggy). Don't bring them back.
- **Always running on phones** (2.13.0): Android keeps one Flutter engine
  outside the screen (`KeepRunning.kt` `SidekickEngine`, cached;
  MainActivity borrows it and never destroys it), `SidekickService` is
  sticky and doesn't stop with the task, `BootReceiver` starts it at boot,
  Settings → Keep running in the background (pref `keepRunning`) plus a
  battery-optimisation row. With no screen, `sidekick/android` is answered
  by the engine's background handlers (notifications, sounds: `Sounds.kt`);
  MainActivity takes over while open. iPhone: `KeepAlive` in AppDelegate
  plays silence (mixes with others) and revives itself after interruptions,
  route changes, media resets and via a 5 s watchdog. iOS still stops apps
  swiped away.
- **Ping** (`/v1/ping`, the card's Ping button): the other device rings
  the owner's ringtone (`tool/sounds/ping_ringtone.mp3` → `ping.wav`, kept
  whole and loud by `prepare_sounds.py`) **on repeat until Found It!** on
  it (`ui/ping.dart`, `AppState.ringingFrom` / `foundIt`). Looping is native:
  `loopSound` / `stopLoop` on the Mac, iPhone (playback category: through
  the silent switch) and Android (alarm volume: heard on silent) channels,
  PlaySound with `SND_LOOP` on Windows. One ping at a time: while it rings,
  the server answers another with 409 and the sender shows "This device is
  already being pinged" (`showAlreadyPinged`). In the tray the window
  opens; a phone in the background gets a notification. Plays whatever
  Settings → Sound says.
- **Links and notes** (3.0.2, `/v1/text`, every look): send a link or a
  short note (up to `maxTextMessage`, 20,000 characters) to a paired
  device: a device's hold menu → "Send text or a link"
  (`askAndSendText`, with Paste), or the Send tab's Text or link / Paste
  (they go as messages). The receiver **always asks, Copy or Open** (Open only for a
  link: `linkIn`, http/https only, "www." gets https; a note with a link
  in it gets Open too), **even from favourites / Quick save** (the owner's
  call): never saved as a file (`ui/text_messages.dart`
  `showReceivedText`, `ReceivedTextDialog`; `AppState.texts`). The card
  (3.0.3, the owner's design): the link / note icon on the left of "Pixel 9
  sent a link", **✕ in the top-right corner and no Close button**; a link
  shows its site big ("bbcgoodfood.com", `linkSite`) and the rest under it;
  "Open link" / "Copy link" / "Copy text"; Copy says "Copied" on the button,
  then the card closes; Enter does the main action, Esc closes; buttons sit
  side by side on computers, stacked full width (main on top) on phones.
  The tray
  opens the window (like Ping); a phone in the background gets a
  notification (`OfferNotifications.showText`). Opening uses
  `url_launcher`. Longer text, and devices before 3.0.2 (they answer 404),
  get a .txt file the old way (`_sendTextAsFile`). Rendered by
  `tool/transfer_shots_test.dart` (`text_link*.png`, `text_note*.png`).
- **Steady connections:** Android's `SidekickService` holds a high-perf
  Wi-Fi lock (`WAKE_LOCK`) so Wi-Fi doesn't doze with the screen off; the
  Mac holds a `latencyCritical` activity (`MainFlutterWindow.awake`) so App
  Nap doesn't throttle it in the menu bar; `PeerClient._send` retries once
  on a dead kept-alive connection (always for GET, otherwise only if the
  request never went out).
- **Transfers carry on after a drop** (3.0.0): to a device on 3.0+
  (`_resumes`, from its announced version) files go over Wi-Fi in 4 MB
  parts (`/v1/fs/upload/part`, `PeerClient._wifiUploadInParts`, one
  `uploadId` per file; it starts with an empty part that asks where the
  other side is). When the connection drops (`SidekickException.
  connectionLost`), `AppState._resuming` looks for the device
  (`findDevice`: last address, the network sweep, Apple's link,
  Bluetooth; up to 45 s), gets a fresh client (maybe a new address or a
  direct link) and carries on; the screens say "Reconnecting…".
  Downloads resume with `offset` (the answer's `x-sidekick-offset` says
  where it starts). The server remembers finished uploads for 10 min, so
  a lost last answer never makes a second copy, and counts Wi-Fi parts
  for the receiver's progress. **Stop on the receiver** (5.0: the card and the corner
  pop-up, `TransferOffer.stopReceiving`): the half-way file is dropped and
  every further upload with that ticket gets 410 "<name> stopped
  receiving", which the sender shows as "<name> stopped the transfer".
  Wi-Fi parts are 8 MB (the server takes up to 16 MB since 3.0), the next
  one read while the current one is sent. **Stop** while sending (`OutgoingSend.
  cancel`) tells the receiver (`/v1/transfer/cancel` on an accepted offer
  → `TransferOffer.stopped`, half-sent parts deleted). Older devices get
  the single-stream upload, without resuming.
- **Security of Browse files** (25 Dec 2026, the owner's call: "secure
  everything"): `FileService.canRead` / `canWrite` (platform/files.dart,
  `test/file_guard_test.dart`), checked by the server's list, download,
  mkdir and upload-to-folder (403 "Sidekick doesn't share that folder").
  Never readable or writable by a paired device: Sidekick's own data
  (`getApplicationSupportDirectory`: this device's key, every pairing
  key), SSH/GPG/cloud keys, keychains, password stores, browsers'
  profiles; never writable: folders whose files run at login (Startup,
  LaunchAgents, autostart, systemd user units); and no hidden (dot) file
  is put into a browsed folder. Paths are compared after `..` and links
  are resolved (`FileService.canonical`). File names lose direction marks
  (U+202E…) and every Windows device name. JSON bodies and upload parts are
  read with their limit as they arrive (no memory flood before pairing);
  at most 10 new pairing requests a minute. Bluetooth already refuses
  replays (timestamp + nonce).
- **Plain-language errors** (3.0.0; a pop-up since 3.0.5, the owner's
  call): `core/errors.dart` `explainError` turns any error (an exception,
  or a message from the other device: older devices send the same words,
  so they're recognised there, never changed on the wire) into a
  `Problem`: a title, why, one to three steps, and maybe a
  `ProblemAction` (Try again, Pair again, Turn on Bluetooth, Open
  Settings). `describeError` is just the why, for inline text. **Every
  error is a pop-up with Close** (`showError` in widgets.dart,
  `ProblemDialog`: Enter and Esc close it; the fix button shows only when
  the call can do it: `onRetry`, `state` + `pairDevice`; the same problem
  twice opens one pop-up). Errors from AppState go through
  `Notice.problem` (the shell calls `showError`); a send's failure isn't
  repeated while its sending screen shows it (`OutgoingSend.watchers`).
  Never show `'$e'` to people. Tests: `test/errors_test.dart`.
- **Successes are a short notice, one at a time** (4.0: when another is
  waiting, the one up leaves 3 s after it appeared; `ui/notices.dart`, 3.0.5, the owner's
  call: no more snackbars): `showNotice` (or a plain `Notice` from
  AppState) slides up at the bottom (above the phone's tab bar), a thin bar
  along its bottom empties over 5 s (10 s for long news, never more), then
  it fades. Hover or touch pauses it; swipe or ✕ closes it; one shows, the
  rest wait (`NoticeCenter`). `NoticeArea` sits in MaterialApp's
  `builder`, over every screen. Reduced motion: no slide. Screen readers
  hear it (live region; ✕ is its own button). Flat (no shadow), colors
  from the theme's snackBarTheme. Tests: `test/notices_test.dart`;
  renders: `tool/transfer_shots_test.dart` (`notice*.png`,
  `problem*.png`).
- **Can't reach a device** (3.0.0): Files and Remote show one calm card
  (`UnreachableDevice`: "Looking for …" / "Can't reach …", last seen,
  what to check, Try again, Find nearby) and look for it as soon as they
  open; they load / connect by themselves once it answers. Remote dials
  again (3 times) when the connection drops. Device cards say how a device
  is reached (`connectionLabel`: Same Wi-Fi, Direct Wi-Fi, Bluetooth) or
  "Not reachable · seen 4 min ago" with Try again instead of a dead Send.
  Sending to a device not heard from lately looks for it first.
- **One look: Sidekick 4.0** (the owner's call, 13–14 Nov 2026; Nothing,
  Liquid Glass and Make theme are deleted, a saved `look` is ignored): the
  regular dark look from the owner's Figma design (`design/figma/prototype/
  *.png`, the clickable emulator `design/emulator/`, Design canvas
  https://claude.ai/artifact/N5YczZk3EXsqbULx56Qfxf): #121212 page, #1c1c1c
  panels, white pill buttons, colour only where it means something, Inter
  (bundled, `assets/fonts`, Latin subsets). `ui/app_theme.dart`
  `sidekick4Scheme` / `sidekickTheme`; dark only. **No attention dots,
  badges or counters** (the owner's call): the amber "Needs you" card says
  it.
  - **Screens are rebuilt to match the design, not recoloured** (the owner:
    "it looks like a recolored version"), and **less bloated by Fitts's
    law**: fewer things per screen, whole rows as tap targets, the main
    action big and near the thumb, the rest behind a hold (`showActions`),
    nothing under 44 pt. Building blocks: `ui/kit.dart` (`K` colours,
    `KTitle`, `KSub`, `KLabel`, `KPanel`, `KDeviceTile`, `KRow`, `KPill`,
    `KDevicePicker`, `showActions`). Check a screen against its design
    picture side by side (CI renders: below). Method:
    `design/4.0-build-plan.md`.
  - Phones: the floating dock (`ui/dock.dart` `FloatingDock`): Devices ·
    Chat · Send · Remote · Settings; the chosen tab a white pill with its
    name, the others icons; a finger can slide along it; tabs glide in
    from their side. Computers: `SideRail` (the "sk" logo, round buttons,
    the chosen one white); from 1000 wide the Devices list sits beside its
    Chat. Files is not a tab: Browse files is a device's own screen
    (`showFilesOf`, from its hold menu).
  - Devices (`devices_page.dart`): amber "Needs you" for waiting requests
    (`AppState.waitingOffers`), Favorites, Paired, dashed Nearby; tap a
    device → its Chat, hold → Browse files / Remote / Send text / Ping /
    Favorites / Unpair. Chat (`chat_page.dart`, `core/history.dart`: every
    file, link and note per device, 500 each, `history.json`; 6-digit codes
    get a big Copy code, everything else is held for its actions). Send
    (`send_page.dart`: Files / Photos & videos / Text or link / Paste
    tiles, the selection kept across tabs, Send per device). Sending (a
    ring with the percent and time left, each file's bar, Stop) and the
    incoming request (amber card, Decline / amber Accept; a sheet on
    phones) in `transfer_screens.dart`. Remote (device panel, dotted
    touchpad, Left click (hold: keep it down) / Right click / Keyboard,
    four shortcuts + More). Settings (whole-row switches, green).
- **App icon, in Settings only** (4.0, the owner's call: never in the
  first-time setup): the eight "sk" icons from `design/logo-sk/` (Ink,
  Paper, Sky, Amber, Mint, Signal, Chrome, Dusk). **Ink is the default
  and the app's own icon** everywhere (4.0.1, the owner's call; Dusk was
  4.0.0's). `tool/make_icons.py` `sk_icons()`
  makes them all: iPhone alternate icons (`AppIcon-Dusk`… in
  `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES`), Android launcher
  `activity-alias`es (`.LauncherDefault` = Ink, `.LauncherDusk`…,
  MainActivity `setAppIcon`), the Mac Dock while running (`setDockIcon`,
  `assets/icons/dock-*.png`) and the Windows window/taskbar
  (`assets/icons/*.ico`, by its full path next to the .exe: a relative
  path never loaded, 4.0.0; the .exe's own can't change). Tray and menu-bar
  icons stay as they are. `AppState.appIcon` (pref `appIcon`),
  `platform/app_icon.dart` `AppIcon.apply`.
- **Home-screen widgets** (4.0, iPhone and Android): small "Last file"
  (or "Ready to receive") and medium "Devices" (up to three, Send and
  Ping). `platform/home_widgets.dart` writes what they show at most once a
  second (`updateWidgets`); taps open Sidekick with `sidekick://open`,
  `send?id=` (Send for that device) or `ping?id=`, taken on start and on
  resume (`takeWidgetLink`). iPhone: SwiftUI widgets in the SidekickLive
  extension (`SidekickLive.swift`), data through the App Group
  `group.dev.sidekick.sidekick` (both targets' entitlements; the TestFlight
  job renames it with the bundle id), links caught by `WidgetLinks` (a
  Flutter scene delegate) and the `sidekick` URL scheme in Info.plist.
  Android: `SidekickWidgets.kt` (`SmallWidget`, `DevicesWidget`,
  RemoteViews, `res/layout/widget_*.xml`), answered on
  `sidekick/background` so they update with no screen open.
- **Always accept from a device / Quick save** (2.18.0, every look): the
  Accept card's "Always accept from …" tick and the Nothing device page's
  switch add the device to `AppState.alwaysAccept` (pref `alwaysAccept`,
  dropped on unpair). `AppState.quickSave` (`QuickSave`: off = everyone
  asks, favourites = those devices don't, on = no paired device asks; pref
  `quickSave`, default favourites; the old `askBeforeReceiving` false
  becomes on) is Settings → Quick save. The server asks per device
  (`askBeforeReceiving(peerId)` → `asksBeforeReceivingFrom`): when it
  doesn't ask, the offer is accepted at once and no card shows.
- Devices announce their release (`DeviceInfo.app`, "2.2.0"); a paired card
  shows "Update Sidekick on it" when the other device runs an older one.
- **iPhones can't be controlled** (Apple allows no app to): Remote on an
  iPhone shows only why (`_IphoneCantBeControlled`, no input session, no
  touchpad), iPhone device cards have no Remote shortcut, and a one-time
  pop-up says so the first time a device pairs with or picks an iPhone
  (`showIphoneRemoteNotice`, pref `iphoneRemoteNotice`).
- There is no Media feature (removed in 2.2.0: iPhones can't control other
  apps' playback). Don't bring it back.
  - iPhone and Mac use native CoreBluetooth, not the plugin: the plugin
    reported no devices on Apple.
  - Windows advertises through `addService` only. Its advertiser rejects
    service IDs.
- Mac secrets live in a 0600 file, never the keychain (an unsigned app gets
  endless keychain password prompts).
- Develop on `claude/sidekick-app-architecture-main`, the repo's default and
  only branch (the owner's call, 15 Oct 2026: it was
  `claude/sidekick-app-architecture-8ilytw`, renamed on GitHub). A session
  set up with another, random branch name (`claude/brave-goldberg-…` and
  the like) still works here and pushes here; don't leave extra branches
  on GitHub (they confused the owner and their son).
- **Syncing with GitHub (`dankordigital/sidekick`):** the app is written in
  Claude cloud sessions (claude.ai/code: Flutter is there; CI builds all four
  platforms). A copy also lives on the family Mac
  (`~/Documents/GitHub/sidekick`, macOS 12, no Flutter or Xcode). Nobody
  should have to remember to sync (the owner's call), so Claude does it
  without asking:
  - **Before starting work:** `git pull --rebase --autostash`, since the
    other place may have pushed.
  - **After each finished change:** push it (cloud sessions push as usual;
    on the Mac, `printf 'y\n' | ./sync.sh "<what changed>"`, which pulls,
    commits everything and pushes, never uploading to the hosting). Don't
    push half-done work.
  - If it stops on a conflict, explain it to the owner and resolve it with
    them. Never force-push.

## Releasing

The owner wants finished work released right away: once a feature or fix
is done and CI is green, release it (next patch version unless they name
one) without asking.

1. Push to the branch. CI runs tests and builds all four platforms.
2. Run the `Build` workflow (workflow_dispatch) with `release_tag: vX.Y.Z`.
   It builds everything and publishes the release: `SidekickSetup-X.Y.Z.exe`,
   `Sidekick-X.Y.Z-Apple-silicon.dmg` / `.pkg`, `Sidekick-X.Y.Z-Intel.dmg` /
   `.pkg` (2.16.0, the owner's call: one app per kind of Mac; CI thins the
   universal build with `ditto --arch` and signs each again, ad hoc),
   `Sidekick-X.Y.Z.apk`, `Sidekick-X.Y.Z.ipa`, `altstore.json`.
3. Nothing to bump on the website: released, it offers the newest release
   by itself within 10 minutes of all its files being up (unless the panel
   pinned a version).
4. Add the version to the top of `VERSIONS.md`.
