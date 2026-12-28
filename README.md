# EmberState

A one-switch, offline iPhone light that shows the estimated metabolic window from the time since your last meal.
No accounts, no server, no history, no streaks, no analytics, no third-party code. Not a medical app.

## Run it
1. Open `EmberState.xcodeproj` in Xcode 16 or later.
2. In `Config/EmberConfig.xcconfig` set `DEVELOPMENT_TEAM`, and change the name or IDs if you like.
3. Run the `EmberState` scheme. It already points at `Config/EmberState.storekit`, so purchases work locally.

The app runs on iPhone and iPad (iOS 17+) and carries a watchOS 10 app.

## Layout
| Folder | What is in it |
|---|---|
| `App/Views/Home/` | The home screen: sky by time of day, trail, the two-place switch, hold to end |
| `App/Views/Screens/` | Onboarding, right now, when to stop, break-fast, pings, unlock and help |
| `App/Religious/` | Ramadan, Jewish fast days, other traditions, custom window, city choice |
| `App/` | The rest of the app: settings, styles, StoreKit 2, timeline wallpaper, Siri phrases |
| `Widgets/` | Home, StandBy and Lock Screen widgets, Live Activity, Control |
| `Watch/` | The watch app |
| `Shared/Core/` | Pure logic (phases, religious times, sky, reminder plan), also a Swift package |
| `Shared/` | App Group store, the one start/end controller, sprites, intents, notifications, watch sync |
| `Shared/Fonts/` | Silkscreen, Sofia Sans Extra Condensed and Instrument Sans, with their OFL licences |
| `design/sprites.py` | Source of the pixel art and app icon. Run it after editing |
| `design/home-v2-spec.md` | The home screen specification |
| `Tests/` | Logic tests: `swift test` |
| `ci/screenshots.sh` | Boots simulators and saves screenshots of the demo states |

## Safety rules in the code
- A fast of 24 hours or more is never ended by one tap, on any route. `FastController` refuses, and only a
  hold-to-confirm or an intent confirmation goes through (`Shared/Core/EndGuard.swift`).
- Dry religious fasts show no drink, water or salt prompt inside the window. Past 30 hours dry the app says
  to eat, drink and get medical advice.
- Religious times are worked out on the phone and always carry "confirm with your mosque, rabbi or community".
- Nothing ahead of the current moment is teased: no countdown, meter or preview toward 24 hours or beyond.
- Safety notes and every safety screen are free.

## Location
Religious times and the sky use a city chosen from an offline list, or one "when in use" location read.
It is stored on the device only.

## Demo states
Debug builds take launch arguments, used for screenshots:
`-EmberDemo eating|2h|9h|15h|21h|30h|dry|ramadan|jewish|onboarding` (replaces stored data),
`-EmberDemoScreen settings|styles|religious|rightnow|whentostop|backdate|safety|wallpaper|unwell|breakfast|hold`
`-EmberDemoSky dawn|day|sunset|night`, and `-EmberDemoMotion boot|home` to play motion without
taps (first-run boot, or start, stage change and stop on home).

## CI
Each push runs `swift test`, builds the app, widgets and watch app, and takes screenshots on an iPhone,
an iPad and a watch simulator, plus short iPhone recordings of the motion. The screenshots, recordings and the string catalog as Xcode extracts it, are in the
run's `screenshots` artifact.

## Info.plist and entitlements checklist
- [x] App Group `$(APP_GROUP_ID)` in the app, widget and watch entitlements. Register it in the developer portal.
- [x] `NSSupportsLiveActivities` in `Config/App-Info.plist`.
- [x] `EmberAppGroup` in the plists, so code and entitlements use one ID.
- [x] `NSLocationWhenInUseUsageDescription` in `Config/App-Info.plist`.
- [x] Privacy manifest for `UserDefaults` (reason 1C8F.1).
- [x] StoreKit test file with the non-consumable `lifetime_unlock`.

## App Store Connect
Create a non-consumable `lifetime_unlock`, set the US price to $1.99, then set custom prices per country:

| Tier | Example countries | About |
|---|---|---|
| 1 | US | $1.99 |
| 2 | Mexico, Brazil, Poland | $1.49 |
| 3 | India, Pakistan, Indonesia | $0.99 |

The app shows whatever price StoreKit returns.

## Free and unlocked
Free: the switch, phases, all presets and religious windows, backdating, default reminders, safety notes, buddy,
sounds, the watch app.
Unlocked: Live Activity, widgets and StandBy, Siri, Control and Action button, timeline wallpaper, green screen,
custom ping times.

## iOS limits worth knowing
- A Live Activity ends after 8 hours. Opening the app restarts it; widgets cover longer fasts.
- A Live Activity cannot change phase by itself without a server. It shows "Next phase reached" until the app is opened.
- The Watch Smart Stack mirror needs iOS 18. Control Center needs iOS 18.
- Apps cannot set the wallpaper. Users add the "Get Timeline Wallpaper" action to their own shortcut.

## Not built yet
- Watch complications and a watch Smart Stack widget (they need a watch widget extension).
- The "new stage" in-app banner, and the unlock pixel burst.
- A pixel-digit StandBy clock: StandBy shows the small widget.

## Judgment calls to check
- A carb-heavy last meal moves fat burn to 15h, ketosis to 21h and deep to 27h.
- No preset goes past 72h, and religious dry fasts never get drink or salt reminders.
- A window fast keeps counting for 12h after its end unless "I ate" is tapped, or until the next window starts.
- Ramadan windows exist only in the computed Umm al-Qura month, with a one-day sighting offset either way.
- Fasts over a day that have a fixed end (Yom Kippur) show the countdown to nightfall, but no meter.
- A change of city or method that moves the open window by two hours or less counts as the same fast. A larger
  move, or removing the window, carries the running fast on as an ordinary timer.
- "Call for help" picks the emergency number from the phone's region (911, 999, 000, 111, 101, else 112).
