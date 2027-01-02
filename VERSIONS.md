# Sidekick versions

Every release, newest first, with its biggest features and fixes. Add an
entry here with each release (see "Releasing" in `CLAUDE.md`). The history
starts at 1.1.3.

## 5.2.0 · Sidekick in the terminal
- **A command line** for Linux, Mac and Windows: `sidekick pair`, `devices`, `send`, `text`, `receive`, `ping`, `unpair`. It works without the app and on a computer with no screen, and takes pipes (`tar cz folder | sidekick send - --name folder.tar.gz`). The same encryption and pairing as the app, as a device of its own.
- The Linux packages include it: `sidekick` opens the app, `sidekick send …` is the command line. Mac, Windows and servers: the `sidekick-cli` files.
- Paired devices can send to it while `sidekick receive` runs, but never browse or control the computer through it.
- If an update can't be put in place, Sidekick opens again as it was.

## 5.1.5 · Videos open in the gallery too
- **Open on a received video** (Android) shows it in the same gallery as your photos, never in a file manager.

## 5.1.4 · Your own gallery, on every Android phone
- **Photos & videos opens your photos,** not the Files app: Android's own photo picker, with your albums, on every make of phone.
- **Open on a received photo or video in Chat** shows it in the gallery (Photos on iPhone). It used to open the folder it had been moved out of.
- Sidekick finds the phone's gallery whoever made it: your default app, else the maker's own (Nothing, Samsung, Xiaomi, OPPO, realme, OnePlus, vivo, Honor, Huawei, Motorola, Sony, ASUS, TECNO…).

## 5.1.3 · A new Mac installer window
- The .dmg window is redesigned in Sidekick's own colours: "Install Sidekick", Sidekick → Applications on one panel, a hint for when macOS blocks it the first time (Privacy & Security → Open Anyway), and the real app on a laptop and a phone.

## 5.1.2 · Pick your language

- Settings → Language: choose any of the 21 languages, or follow the
  system's (the default). The app switches at once and stays in Settings.
- The Windows installer and uninstaller speak the same 21 languages:
  Windows' display language, or the picker at the top left of the first
  page. Arabic reads right to left.

## 5.1.1 · The global language update
- **Sidekick speaks your language:** it follows the system's language by itself, in 21 languages: English, Polish, German, French, Spanish, Italian, Portuguese, Dutch, Swedish, Czech, Russian, Ukrainian, Turkish, Arabic (right to left), Hindi, Indonesian, Vietnamese, Japanese, Korean, and Chinese (Simplified and Traditional). Every screen, error, notification, home-screen widget and the tray menu; counts use each language's own plural forms. Any other language shows English.
- **Change it per app:** Android 13+ and iPhone/Mac list Sidekick's languages in the system settings (Apps → Sidekick → Language).
- Vietnamese uses the system's font (the bundled one lacks some of its letters).

## 5.1.0
- **Sidekick updates itself:** a minute after it starts and every six hours it asks GitHub for a newer version, downloads it and installs it once nothing is being sent or received. Windows: the installer runs silently (Windows asks once) and starts Sidekick again. Mac: the new app replaces this one and opens (or the .dmg opens, if this copy can't be replaced). Linux AppImage: replaced and restarted. Android: Android's installer asks "Update Sidekick?". iPhone: says a new version is out (AltStore updates it). Settings → Updates: "Update automatically" (on) and "Check for updates". The privacy policy says so.
- **A desktop layout on computers:** a real sidebar (sections, your devices with a status dot, "Ready" at the bottom) instead of the phone-style rail, denser text and smaller buttons, hover states.
- **The window opens at 4:3** (1120 × 840) on Windows, Mac and Linux.

## 5.0.0
- **Stop on both devices:** the receiving device now has Stop too (the phone's card, the computer's corner pop-up). It keeps the files already in, drops the one that was half-way, and the sender hears it at once ("Pixel 9 stopped the transfer").
- **Hide, then find it again:** files coming in show on Devices as "Receiving from …" with the percent; tap it for the card. The sheet's handle sits in the middle.
- **Faster Wi-Fi transfers:** 8 MB parts instead of 4 MB, the next part read from disk while the current one is on the network, no copying of each slice, and the receiver no longer forces every part to disk before answering.
- **Motion that comes into focus:** everything that enters blurs in; lists (sending, Chat, Devices) blur and fade at the edge as they scroll; the sending percent rolls digit by digit, blurred while it moves. Reduced motion turns it off.

## 4.0.3
- **The tray panel in the 4.0 look** (Windows and Mac): the dark page and panels, device tiles in their colours (connected ones first, with Send and Ping), line icons, a green "Ready", and Open Sidekick as a white pill.

## 4.0.2
- Messages and files arrive quietly: a sound, no big pop-up; phones show a notification titled with the sender ("MacBook Pro") and what they sent. The sender gets no "Sent" notice; the Chat shows ✓✓ once it's delivered.
- **Remote's touchpad on phones:** moving a finger up or down moves the
  pointer instead of scrolling the page; a tap clicks, holding still for
  half a second (or a two-finger tap) right-clicks.
- **Devices find each other on Wi-Fi again:** Android let go of the lock
  that lets it hear other devices as soon as you left the app (or never
  took it when Sidekick started in the background), so phones stopped
  seeing computers. And every device now also asks each address on the
  Wi-Fi, which finds devices on routers and mesh systems that block the
  usual announcements (before, only iPhones did).

## 4.0.1
- **Sidekick on Linux, on almost any distribution** (x64 and ARM64): an
  AppImage that runs everywhere, a `.deb` (Debian, Ubuntu, Mint, Pop!_OS),
  an `.rpm` (Fedora, openSUSE, RHEL), a `PKGBUILD` for Arch, Manjaro and
  EndeavourOS, and a `.tar.gz`. Send and receive files, Chat, the tray
  icon, notifications, sounds, Open when you log in, app icons, and remote
  control of the Linux computer (`xdotool` on X11, `ydotool` on Wayland).
- **Mac:** changing the app icon now changes Sidekick.app itself, so
  Finder and the Dock show it when Sidekick is closed too.
- **Ink is the new default app icon** (Dusk and the others are still in
  Settings → App icon).
- **Changing the app icon works on Windows** (the window and taskbar
  icon); in 4.0.0 the icon file was never found, so nothing changed.
- **Closer to the design:** the design's own icons everywhere (dock, side
  rail, devices, Send, Chat), devices coloured by kind (phones blue,
  computers green, tablets amber), lighter text weights like the design,
  more room under titles, and labels centred in their buttons.
- **Chat:** search this chat, and ⋯ for Browse files, Ping and Clear this
  chat; day labels (Today, Yesterday, Tuesday).
- Text sizes stay within reason (90–130 %), so screens never get too big
  or too small; text lines up with icons.
- Notices one at a time really work now; Sending says "About 2 seconds
  left", centred.

## 4.0.0
- **A new Sidekick, built to the owner's design:** one dark look (#121212,
  white pill buttons, colour only where it means something, Inter), every
  screen rebuilt to match the design rather than recoloured, with fewer
  things per screen and bigger targets (whole rows, the main action near
  your thumb, the rest behind a hold). The Nothing look, Liquid Glass and
  Make theme are gone.
- **Chat for every device:** everything you sent a device and got from it
  (files, photos, links, notes) in one place, newest at the bottom, with a
  message bar to send a note or files. A 6-digit code gets a big Copy
  code; hold anything else for its actions.
- **A Send tab:** pick files, photos, a note or what's on the clipboard,
  then Send to any device. Sending shows a big ring with the time left and
  each file's own bar; a request to send you files is an amber card with
  Decline and Accept side by side.
- **The floating dock on phones** (Devices · Chat · Send · Remote ·
  Settings): slide a finger along it to switch, tabs glide in. Computers
  get a side rail, and on a wide window the device list sits beside its
  Chat.
- **Devices:** "Needs you" in amber when a device waits on you, Favorites,
  Paired and Nearby; tap a device for its Chat, hold it for everything
  else. Remote and Settings are simpler too.
- **Choose your app icon** (Settings → App icon): eight new "sk" icons;
  Dusk is the new default.
- **Home-screen widgets** on iPhone and Android: the last file you got,
  and your devices with Send and Ping.
- **Only verification codes reach your computer** from an Android phone's
  notifications ("Copy code 482913"), never the messages themselves.
- Notices show one at a time.

## 3.0.5
- **When something goes wrong, Sidekick says what and how to fix it:**
  every error is now a pop-up with a clear title ("Couldn't send to
  Pixel 9"), why, numbered things to try, a Close button, and a button that
  fixes it where one can (Try again, Pair again, Turn on Bluetooth, Open
  Settings). It knows about 20 kinds of problem: not on the same Wi-Fi,
  not paired anymore, a wrong or expired code, no space, a missing
  permission, Windows Firewall, an older Sidekick, and more.
- **Successes are a short notice at the bottom** ("Sent 3 photos to
  Pixel 9", "Paired with MacBook Pro") with a bar showing when it goes
  (5 seconds). Hover or touch to keep it, swipe or ✕ to close it.
- **Plainer words everywhere:** no more TLS, AES-256-GCM, certificate or
  Bluetooth LE; buttons say what they do; empty screens say what to do
  next.
- **Fits every screen:** nothing is cut off with big text on a phone,
  tablets get the computer layout, tap areas are bigger on phones, text is
  easier to read in the Nothing look, and the app does less work during
  transfers.
- **The website demo works in Chrome, Edge, Firefox, Safari, Opera and
  Samsung Internet**, on computers and phones (it crashed in Chrome on some
  Linux computers and drew garbled text on iPhones); a browser that can't
  run it shows a picture and what to do.

## 3.0.4
- **Notices go away by themselves:** "Received …" with Show in folder (or
  Open in Photos) used to stay on screen until tapped; now it closes after
  6 seconds, on every platform.
- **Copy on a received link or note never hangs:** if the clipboard refuses,
  the card says so and stays open.
- **The website's live demo is the real thing, on the home page:** the Mac
  and iPhone start unpaired and pair with the 6-digit code or the QR code,
  then Files, Settings, Send, links, Ping and Remote all work.

## 3.0.3
- **A clearer card for links and notes:** the link or note icon next to who
  sent it, ✕ in the corner to close, and a link shows which site it goes
  to ("bbcgoodfood.com") before you open it. Buttons say what they do
  ("Open link", "Copy link"), Copy says "Copied" right on the button, and
  on phones the buttons are full width so nothing is cut off. Enter opens
  (or copies), Esc closes.

## 3.0.2
- **Send a link or a note.** On a device's ⋮ menu: "Send text or a link"
  (with Paste); in the Nothing look, Send → Text or Paste. The other
  device shows it with **Copy**, and **Open** for a link (it opens in the
  browser). It always asks, even from favourites whose files are saved
  without asking, and it's never saved as a .txt file any more.
- In the tray it opens the window; on a phone in the background it comes
  as a notification.
- Devices still on 3.0.1 or older get it as a .txt file, like before.

## 3.0.1
- **A new Windows installer, made for Sidekick:** one clean window in
  Sidekick's colours (light or dark, like Windows), instead of the old
  step-by-step wizard. It shows what Sidekick does, a "Put a shortcut on
  the desktop" tick and where it goes (Change to pick another folder),
  then Install (or Update), a progress bar, and Open Sidekick. Windows asks
  for permission only when you click Install. The privacy policy is one
  click away.
- **Uninstalling** (Settings → Apps → Sidekick) is the same kind of
  window, and also forgets paired devices and settings unless you untick
  it.
- Updating from 3.0.0 or older keeps everything as it was and replaces the
  old installer's entry in Settings → Apps.

## 3.0.0
- **Transfers survive a dropped connection.** If Wi-Fi blinks, the other
  device sleeps for a moment or moves to another network, Sidekick finds it
  again and carries on from where it stopped, instead of failing and
  starting over. Both ways: sending, and downloading from the other
  device's files. (Both devices need 3.0.)
- **Stop a transfer part-way:** the sending screen has Stop, and the other
  device stops waiting and drops the half-sent file.
- **Time left** while sending ("2 min left").
- **One clear "can't reach" screen:** Files and Remote no longer show a red
  paragraph and a technical error. They say "Looking for …", when the
  device was last seen and what to check, with Try again, and open by
  themselves as soon as the device answers.
- **Remote reconnects by itself** when the connection drops.
- **Device cards say how a device is connected:** Same Wi-Fi, Direct Wi-Fi
  or Bluetooth, or "Not reachable · seen 4 min ago" with Try again
  (instead of a greyed-out Send).
- **Errors in plain words** everywhere (no more "SocketException" or
  "No host specified in URI").
- **Tidier look:** one card colour everywhere, Settings lined up with its
  title, device cards in even columns, clearer first-run steps.

## 2.19.0
- **Make your own theme** (Settings → Theme → Make theme…): start from
  Default, Liquid Glass (on Apple devices that have it) or Nothing, pick
  light or dark, then change the accent, background, card and text colors
  with ready-made swatches or Hue / Saturation / Brightness sliders. A
  live preview shows the app changing as you go. Save it with a name;
  it's in the Theme list from then on, with Edit theme and Delete.
- A theme made from Nothing keeps the Nothing screens and app icon, with
  your accent in place of the red.

## 2.18.0
- **The Nothing theme, redesigned** (Settings → Theme → Nothing): ink on
  paper in light mode, paper on ink in dark, lines instead of cards, dotted
  tab icons with their names, and one red button per screen. Green dots
  still mean "connected".
- **Send tab** (in the Nothing theme, where Files used to be), like
  LocalSend: pick files, photos, text or the clipboard (a folder on
  computers), then tap the red button on any device in reach. What's picked
  stays until Clear, so it can go to several devices. **Browse files**
  opens another device's folders full screen (X to close), with **New
  folder** and **Upload here**.
- **Always accept from a device:** tick it on the Accept card, or switch it
  on the device's page, and that device's files come straight in.
  **Quick save** (Settings, and on computers beside Send) picks who skips
  the question: nobody, those favourites, or every paired device.
- **No more "timer" rings** in the Nothing theme.
- Mac and Windows no longer touch the window, Dock or tray icon at start
  unless the Nothing theme is on.

## 2.17.6
- **New look to try: Nothing** (Settings → Theme → Nothing, on every
  device): black and white like Nothing's phones, titles and numbers in
  dots, a floating tab bar, red progress, green dots for connected devices,
  and a device page with Send, Files, Remote and Ping.
- **The app icon changes with it** ("sk." in dots, with a red full stop),
  and back when you pick another theme: on iPhone and Android the home
  screen icon; on Mac the Dock icon; on Windows the taskbar icon; and the
  menu-bar / tray icon on both.

## 2.17.5
- **Fixed: the iPhone froze for good** when the Liquid Glass bar's area was
  tapped during the intro. The glass never holds a touch now.
- **The intro plays once,** the first time Sidekick opens. Every other
  start shows a plain loading screen (logo and a moving bar); waits inside
  the app (opening a folder) use the same bar.
- **A cleaner, flatter look:** no decorative gradients or glows on the send
  and receive screens, welcome, QR code, Accept buttons or the tray panel.

## 2.17.4
- **Fixed: the iPhone crashed when the Liquid Glass tab bar was tapped**
  (iOS 26). The tab bar is now Sidekick's own, on Apple's Liquid Glass.
- **Sidekick always opens:** if it closes right after starting with Liquid
  Glass on, the next start turns Liquid Glass off and says so.
- **Connect a device** is a dialog on computers (it was a phone-style sheet
  that cut off Bluetooth in a short window); on phones the sheet scrolls.

## 2.17.3
- **Wi-Fi first, and it looks it:** the Devices page no longer offers
  "Pair over Bluetooth"; a **Connect** link (chain icon) opens every way to
  connect, Wi-Fi first and Bluetooth last. The welcome screen says "Works
  over Wi-Fi".
- **Bluetooth lets go once Wi-Fi works:** when Wi-Fi reaches a device,
  Sidekick hangs up its own Bluetooth connection to it (after 15 s idle).
  Only that one: headphones and other Bluetooth devices stay connected.

## 2.17.2
- No app changes since 2.17.1: a rebuild of the same app, released after
  the repo gained `sync.sh` and its syncing notes in `CLAUDE.md`.

## 2.17.1
- **Fixed: Open Sidekick in the tray panel opened the app and closed it
  again at once** (Mac and Windows), and the same for the panel's Settings.
- **Smoother:** Liquid Glass buttons and the computer's main panel no
  longer blur live behind themselves (they made screens slow to draw);
  switching tabs no longer draws both tabs at once.
- **Apple-like motion:** pages slide in like on an iPhone, on every
  platform; tabs switch at once with a quick fade; lists rise into place
  with a soft ease-out.

## 2.17.0
- **Liquid Glass everywhere it fits:** with Settings → Theme → Liquid
  Glass, buttons are frosted glass pills in their own colors (`GlassFill`,
  the theme's hue for main buttons), and so are segmented buttons, chips,
  switches, checkboxes, sliders, progress bars, text fields, menus,
  snackbars, tooltips and the selected tab / list row (`glassTheme`).

## 2.16.1
- **Fixed: the Apple-silicon Mac app had no background and its buttons did
  nothing** (2.16.0's see-through glass window). The Mac draws its glass
  itself again.
- The welcome email no longer mentions the clipboard or Screen Mirroring.
- Mac icon pictures in all four macOS looks (Default, Dark, Clear, Tinted):
  `website/mac-icons/`, made by `app/tool/mac_icon_looks.py`.

## 2.16.0
- **Separate Mac apps for Apple silicon and Intel:** each release has an
  Apple-silicon and an Intel `.dmg` and `.pkg`, each with only its own code.
- **Fixed: an M1 Mac showed no pairing code or QR code** with Liquid Glass
  on (the glass view drawn inside the window covered them).
- **Liquid Glass that looks like it:** on iPhone the backdrop has color
  again (even with Pure black or Monochrome) for the glass to show.

## 2.15.1
- **Liquid Glass: nothing hides behind the tab bar** any more: like the
  default bar, every screen ends 16 px above it (Settings' About and the
  Remote shortcuts were under it).

## 2.15.0
- **Simpler, calmer look:** plain rows instead of gradient cards and
  tinted icon tiles, quiet section titles, one Send button per device with
  Browse files, Remote control, Ping and Unpair in its ⋯ menu, and short
  fades instead of bouncing animations.
- **Real Liquid Glass tab bar on iPhone (iOS 26):** with Liquid Glass on,
  the tab bar is Apple's own, swipeable from tab to tab.
- **Phone notifications on your computer** (Android): Settings → Show
  notifications on computers; they appear in the Mac's Notification Center
  or as Windows notifications.
- **Screenshots go to your computer** as soon as you take them (iPhone and
  Android): Settings → Send screenshots to computers.
- **Removed:** the shared clipboard and Screen Mirroring.

## 2.14.0
- **Liquid Glass on iPhone and Mac (iOS / macOS 26 and newer):** Settings →
  Theme → Theme: Default or Liquid Glass, Apple's own glass under the
  tab bar and panels. Frosted, see-through cards and
  dialogs over a soft backdrop in your theme's colors, and a floating glass
  tab bar on the iPhone. Material stays the default, and on every other
  system.

## 2.13.0
- **Screen Mirroring:** a new Mirroring tab on Mac and Windows shows a
  paired iPhone's or Android phone's screen, live and lossless (only the
  parts that change are sent, pixel for pixel). Fast or Sharp, full screen,
  and it turns with the phone. The phone asks first (Always allow skips
  that), then iOS's Start Broadcast or Android's Start now.
- **Phones stay on:** Sidekick keeps running in the background on Android
  (even swiped away, and from the moment the phone starts) and on iPhone
  (until it's swiped away), so what you copy on the computer lands on the
  phone while you're in Chrome or any other app.
- Android: request notifications and Ping now work with Sidekick closed.

## 2.12.0
- **A panel in the tray / menu bar**, like CleanMyMac's: click Sidekick's
  icon for its status, your network, the clipboard, the last file you got,
  and every paired device with Send, Clipboard and Ping, plus a tip; Open
  Sidekick, Settings and Quit at the bottom. It closes when you click
  anywhere else.
- **Auto-load:** Sidekick starts in the tray when you log in (Windows and
  Mac), quietly: no window, no chime. Settings → Auto-load turns it off.
- **One Sidekick at a time on Windows:** opening it again brings back the
  one already running.

## 2.11.0
- **The clipboard shares itself, on every device:** copy, and it's on your
  other devices. iPhone too (while Sidekick is open: iOS allows no more);
  a one-time tip shows how to stop iOS asking "Allow Paste?". A copy made
  while a device is out of reach gets there when it's back.
- **Steadier connections:** Android keeps Wi-Fi awake while Sidekick runs
  in the background, the Mac no longer naps Sidekick in the menu bar, and
  a request that hits a dropped connection is tried again by itself.

## 2.10.1
- **Ping rings your ringtone until "Found It!":** the pinged device plays
  the owner's ringtone on repeat (loud; on Android heard even on silent)
  until someone taps Found It! on it.
- **Fixed: one press, one ping.** Pinging a device that's already ringing
  says "This device is already being pinged" instead of ringing again.

## 2.10.0
- **Live Activities on iPhone:** a transfer's progress on the Lock Screen
  and in the Dynamic Island, receiving and sending: who, what, a progress
  bar and percentage, then Received / Sent (or Declined) for a few seconds.

## 2.9.0
- **Shared clipboard on every device:** copy on one, paste on the other.
  Windows, Mac and Android send what you copy by themselves (Android while
  Sidekick is open); on an iPhone tap Clipboard on the device card. What
  arrives goes straight into the clipboard. Passwords from password
  managers are never shared. Settings → Share clipboard turns it off.
- **Ping:** a Ping button on each device card makes the other device play
  a loud sound (heard even on silent on Android) and say who pinged, to
  find it or get someone's attention.

## 2.8.0
- **Direct Wi-Fi between any two devices, no router needed:** Android ↔
  Android, iPhone ↔ Android, iPhone ↔ Windows, Windows ↔ Mac, Windows ↔
  Windows and Android ↔ computers (iPhone ↔ Mac already had Apple's link).
  An Android phone opens a private network, or a Windows PC a Wi-Fi Direct
  one, and the other device joins it; files and Remote then go at Wi-Fi
  speed instead of over Bluetooth.
- **Works on different Wi-Fi networks too:** Bluetooth only finds the other
  device and hands over the network's name and password.
- **Find nearby:** a device that can't be reached offers to turn on
  Bluetooth to find it.
- **Pair with no Wi-Fi and no Bluetooth:** with no Wi-Fi, an Android phone
  or PC puts a private network in its QR code; the phone that scans it
  joins and pairs.
- iPhones join by themselves where the build allows it; otherwise they show
  the network's name and password to join in Settings → Wi-Fi.

## 2.7.1
- **Fixed: the Mac's red close button quit Sidekick** (2.6.6 and 2.7.0).
  Now it only hides the window: Sidekick keeps running in the menu bar and
  the Dock, still receiving (requests pop up in the corner), until Quit
  Sidekick in the menu bar (or ⌘Q).

## 2.7.0
- **Direct Wi-Fi between iPhones and Macs, no router needed:** iPhone ↔
  Mac, iPhone ↔ iPhone and Mac ↔ Mac find each other and send at Wi-Fi
  speed over Apple's peer-to-peer Wi-Fi (the link AirDrop uses), with no
  shared network and no Bluetooth. Pairing by QR code works over it too.
  The device card says "Connected via direct Wi-Fi".

## 2.6.6
- **The Mac keeps Sidekick in the menu bar:** the red close button no
  longer quits it. Sidekick stays in the Dock and the menu bar (Open,
  Quit), still receiving, and a request pops up the small corner window,
  like on Windows, without taking the focus.
- **A nicer, animated corner pop-up** on Windows and Mac: it rises into
  the corner, rings ripple from the sending device, a countdown runs along
  the top, Accept glows, a ring and bar fill while files arrive, a check
  pops in when they're all in, and it fades away.

## 2.6.5
- **Remote on an iPhone** no longer shows a touchpad that can't work: it
  says iPhones can't be controlled (Apple doesn't allow it) and to use the
  iPhone as the remote instead. A one-time pop-up explains it the first
  time a device pairs with or picks an iPhone; iPhone cards have no Remote
  shortcut.

## 2.6.4
- **Sharper app icons:** the shadow and edge highlight behind "sk" are gone
  (Mac, iPhone, the Liquid Glass icon, the website's tab and home-screen
  icons): they blurred the letters.

## 2.6.3
- **Fixed: Windows crashed when a file request arrived while Sidekick was
  in the tray** (the sender saw "Connection reset by peer"). The corner
  window's skip-taskbar call hit a null pointer inside window_manager.
- **Close works on the sending screen again:** Close and Cancel close that
  screen, even if something opened on top of it; Cancel works even as the
  send moves on.
- **Bluetooth is off by default:** Sidekick uses Wi-Fi and doesn't ask for
  Bluetooth at start. Turn it on in Settings → Bluetooth (or when picking
  Bluetooth in Connect device).
- **Open button on phones:** a received file's folder icon opens the Files
  app at its folder; photos and videos open in Photos / the gallery.

## 2.6.2
- **Closing the window keeps Sidekick in the tray** (Windows) / menu bar
  (Mac), still receiving; Open and Quit are there. A file request then
  pops up a **small window in the bottom-right corner** with Accept and
  Decline, then the progress, and closes by itself when the files are in.
- **Notifications on iPhone and Android:** a request while Sidekick is in
  the background shows Accept / Decline; Android also shows the progress
  and keeps a small "Ready to receive" notification while it runs in the
  background (Back no longer closes it).
- **Wi-Fi first:** Bluetooth is only used when one of the devices isn't
  on Wi-Fi (no more Bluetooth while both are).
- **One QR code for everything:** the QR next to the 6-digit code is the
  same pairing code as Connect device → QR code; scanning either pairs.
- **Faster:** themes are built once instead of on every update, and
  nothing animates while the window is in the tray.

## 2.6.1
- **Photos and videos go straight to Photos / the gallery** on iPhone and
  Android, automatically: whatever is sent to the phone, and whatever it
  downloads from the computer. On Android they're in Pictures/Sidekick and
  Movies/Sidekick. Other files stay in the Sidekick folder. The transfer
  shows "in Photos" / "in the gallery".
- iPhone asks once to add to Photos (add-only: Sidekick can't see the
  library). The privacy policy says so.

## 2.6.0
- **A .pkg installer for the Mac**, next to the .dmg: open it, Continue,
  Install, and Sidekick lands in Applications. Its welcome page has the
  glass "sk", and the privacy policy is its second page. The website
  offers it to Mac visitors under the main download.
- **Privacy policy:** on the website (`privacy.html`, linked in the
  footer and under the download), on a page in the Windows installer
  before installing (and installed as `Privacy.txt`), and in the .pkg.
  No account, no servers, no analytics; what stays on the device, what
  nearby devices see, and every permission and why.

## 2.5.1
- **Sounds play on the Mac:** the chime file went to a folder that didn't
  exist on a Mac (`~/Library/Caches/<app id>`), so no sound ever played;
  it's created now, and sounds use AVAudioPlayer.
- **iPhone sounds** use the media volume (system sounds were muted by the
  silent switch); **Android** keeps its player until the sound ends, on
  the media volume.
- Turning Settings → Sound on plays the chime.
- **Only phones scan QR codes:** Mac and Windows just show theirs.

## 2.5.0
- **Pair with a QR code** (Connect device → QR code), alongside the 6-digit
  code:
  - Every device shows a one-time code (5 minutes, one device). iPhone,
    Android and Mac scan it with the camera and pair with nothing to type,
    over Wi-Fi or Bluetooth.
  - The scanner only accepts the device whose certificate is in the code.
  - The 6-digit code screen shows its QR too, and the code entry has
    "Scan the QR code instead".
  - Camera permission on iPhone, Mac and Android.

## 2.4.1
- **The owner's own sounds:** app startup, a new file request, request
  accepted and request declined (`tool/sounds/`, prepared into WAV by
  `tool/prepare_sounds.py`: trimmed, soft fades, equal loudness). Accept and
  decline play on both devices. Replaces the synthesized chimes.
- **One Sound switch** in Settings for all of them: "Sound enabled" /
  "Sound disabled".

## 2.4.0
- **Playful request chime:** a bouncy "ba-da-ding" when the Accept/Decline
  card appears, on all four platforms (Settings → Request sound, with a
  Play button).
- **Livelier Accept/Decline card:** the app behind blurs and the card
  springs up; its contents cascade in; the device circle breathes and
  "knocks"; the file chip flies in; Accept glows; the countdown turns red
  near the end; confetti on Accept and when everything has arrived.
- **Website tab icon:** favicon and home-screen icon, the glass "sk".

## 2.3.1
- **The startup chime plays:** from `main()`, no longer tied to the
  animation (which "Reduce motion" skips); on the Mac through NSSound
  (`sidekick/macos` → `playSound`), `afplay` only as a fallback.
  Settings → Startup sound has a Play button to hear it any time.
- **Visible icon on the receive card:** the device icon was fixed white on
  the theme's gradient, invisible in dark mode with the black-and-white
  theme; it now uses the theme's matching color.

## 2.3.0
- **New startup chime, on every device:** a soft lift, two mallet notes and
  a warm chord that blooms with the animation (stereo, ~2 s). Mac: afplay;
  Windows: PlaySound; iPhone: a system sound (follows the silent switch);
  Android: a UI sound (follows silent mode). Settings → Startup sound on
  all four.
- **Stability:**
  - Startup never ends on a blank window: a failure shows "Sidekick
    couldn't start" with Try again; bad saved settings, a failing device
    name lookup or any server start error no longer stop the app.
  - Unexpected errors are logged instead of crashing; a part that fails to
    draw shows a short note instead of a red screen.
  - Discovery rejoins the network when it changes (Wi-Fi switch, waking
    from sleep), so devices stop vanishing until a restart; the shown IP
    address updates too.
  - Phones coming back from the background check the server still
    answers and restart it (and discovery) if the system closed them.
  - Stricter checks (`unawaited_futures`, `use_build_context_synchronously`).

## 2.2.0
- **Liquid Glass app icon on Mac and iPhone:** an Icon Composer icon
  (`AppIcon.icon`) that macOS/iOS 26+ render as live glass (Dark, Clear and
  Tinted too); older systems get a pre-rendered glass version.
- **Media removed** (tab, device-card shortcut, Settings switch, Android
  notification access, native media code): iPhones can't control other
  apps' playback, so it never worked the same everywhere.
- **Bluetooth "Message failed authentication" says what to do:**
  - Devices announce their Sidekick release; a paired card shows "Update
    Sidekick on it" when the other one is older, and failed sends say so.
  - Different pairing keys are detected (key fingerprint in every sealed
    message) and shown as "Pair again" instead of endless retries.
  - Every refused Bluetooth message is logged on the receiver with why.

## 2.1.2
- **Sending photos and files over Bluetooth works reliably** (iPhone → Mac
  failed with "Message failed authentication"): files go in 32 KB sealed
  parts, each checked on arrival and resent if a packet got damaged,
  instead of one multi-MB message that one bad packet could fail.
  - Big messages are no longer refused for taking longer than 2 minutes.
  - Message ids start at random per client, so parallel clients can't mix
    chunks; re-pairing takes effect right away over Bluetooth.
  - If it still fails, the error says what it means (and to re-pair).

## 2.1.1
- **"Connect device"** (was "Add device") on the Devices tab, with plain
  options: **Wi-Fi**, **Bluetooth** and **IP address**, each with one short
  line on when to use it.

## 2.1.0
- **Startup animation** on every platform: the "sk" tile pops in, ripples
  spread, the name rises, then it zooms away into the app. A tap skips it;
  reduced motion turns it off.
- **Startup chime on the Mac** (Settings → Startup sound, on by default).
- **Simpler:** Devices has one "Add device" menu (Search Wi-Fi, Pair over
  Bluetooth, Add by IP); Settings descriptions are one short line each.
- **More icons:** tinted icon tiles on every Settings row, icons on section
  labels, Wi-Fi/Bluetooth/offline icons in status pills, icons on snackbars.
- **More motion:** cards, groups, empty states and file rows cascade in; tab
  switches slide and fade; a new track slides in on Media; a radar while
  looking for devices; device cards lift on hover.

## 2.0.2
- **Send files works on the Mac again:** the Mac file picker refused to open
  without a sandbox file entitlement (Sidekick isn't sandboxed) and the
  error was swallowed. The entitlement is declared, the check is skipped on
  Mac, and a picker that can't open now says why. Also fixes Settings →
  "Save received files to → Change" on the Mac.
- **"sk" logo inside the app:** the side rail and welcome screen show the
  monogram (3.png); the wide wordmark stays on the website only.

## 2.0.1
- **App icons are the "sk" monogram** (`website/3.png`) everywhere the
  system shows Sidekick: Mac dock, Windows desktop/taskbar/Start menu and
  installer, Android and iPhone home screens, at every size, with a little
  more breathing room around it. The website keeps the wide wordmark
  (`website/2.png`), and so does the logo inside the app.
- The logo inside the app is 10 px smaller (welcome screen 206 px wide,
  desktop side rail 66 px).

## 2.0.0
- **New logo:** the wide SIDEKICK wordmark (`website/2.png`) on app icons
  (replaced by the "sk" monogram in 2.0.1), in the app and on the website.
- **Redesign, still Material You** (wallpaper/theme colors unchanged):
  - One app-wide theme (`main.dart`): bold headlines, soft 16–28 px shapes,
    44 px buttons, rounded outlined fields, check icons on switches, the
    current Material 3 progress bars and sliders, floating rounded
    snackbars, restyled navigation rail/bar, fade-forward page transitions
    on Android/Windows, and a fade-through between tabs.
  - Pages (`PageFrame`) get a subtitle line (e.g. "1 paired · 1 connected")
    and never stretch wider than 1080 px on big screens.
  - Devices: a gradient "This device" hero card with Wi-Fi and Bluetooth
    status pills; paired cards with a status pill, one "Send files" button
    and icon shortcuts to Files, Remote and Media.
  - Shared pieces: `GradientBadge` (the signature icon tile) and
    `StatusPill`. Empty states use the gradient tile.

## 1.1.3
- **Styled Mac installer:** the .dmg opens on the purple background with an
  arrow; drag Sidekick (right) into Applications (left).
- Everything from the 1.1 line, which is where the history starts:
  - **Bluetooth that works on Apple:** iPhone and Mac use Sidekick's own
    CoreBluetooth code (`SidekickBLE.swift`). Mac ↔ iPhone pairing and
    transfers work with no Wi-Fi.
  - **Bluetooth on Windows:** Windows now finds devices (a subscription
    Windows doesn't support used to abort setup) and can be found
    (advertises through the GATT service).
  - **Bluetooth look-alikes filtered:** only devices that really advertise
    Sidekick are listed. Apple's shared background bitmask no longer shows
    random devices.
  - **Clear Bluetooth problems:**
    - An old system pairing ("Peer removed pairing information") says to
      forget the device in Bluetooth settings.
    - Windows' LE service being off (0x80070422) lists what to check.
    - Both have Settings buttons.
  - **Ask before receiving:** the sender sees a full-screen "Waiting for
    permission…", then a progress ring and bar, then Sent / Declined / No
    answer, and it closes by itself. The receiver gets an animated
    Accept/Decline card with a countdown and live progress.
    - Uploads to the receive folder need a ticket from an accepted offer.
    - Settings → "Ask before receiving files" (on by default).
  - **Live progress over Bluetooth** on both sender and receiver.
