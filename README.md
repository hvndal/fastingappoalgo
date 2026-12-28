# EmberState

A one-switch, offline iPhone light that shows the estimated metabolic window from the time since your last meal.
No accounts, no server, no history. Not a medical app.

## Run it
1. Open `EmberState.xcodeproj` in Xcode 16 or later.
2. In `Config/EmberConfig.xcconfig` set `DEVELOPMENT_TEAM`, and change the name or IDs if you like.
3. Run the `EmberState` scheme. It already points at `Config/EmberState.storekit`, so purchases work locally.

## Layout
| Folder | What is in it |
|---|---|
| `App/` | Screens, StoreKit 2, timeline wallpaper, Siri phrases |
| `Widgets/` | Home, StandBy and Lock Screen widgets, Live Activity, Control |
| `Shared/` | Phase logic, App Group store, sprites, intents, notifications |
| `Shared/Fonts/` | Silkscreen, Sofia Sans Extra Condensed and Instrument Sans, with their OFL licences |
| `design/sprites.py` | Source of the pixel art and app icon. Run it after editing |
| `Tests/` | Logic tests: `swift test` |

## Info.plist and entitlements checklist
- [x] App Group `$(APP_GROUP_ID)` in both entitlements files. Register it in the developer portal.
- [x] `NSSupportsLiveActivities` in `Config/App-Info.plist`.
- [x] `EmberAppGroup` in both plists, so code and entitlements use one ID.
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
Free: the switch, phases, all presets, backdating, default reminders, safety notes, buddy, sounds.
Unlocked: Live Activity, widgets and StandBy, Siri, Control and Action button, timeline wallpaper, green screen, custom ping times.

## iOS limits worth knowing
- A Live Activity ends after 8 hours. Opening the app restarts it; widgets cover longer fasts.
- A Live Activity cannot change phase by itself without a server. It shows "Next phase reached" until the app is opened.
- The Watch Smart Stack mirror needs iOS 18. Control Center needs iOS 18.
- Apps cannot set the wallpaper. Users add the "Get Timeline Wallpaper" action to their own shortcut.

## Judgment calls to check
- A carb-heavy last meal moves fat burn to 15h, ketosis to 21h and deep to 27h.
- No preset goes past 72h, and religious dry fasts never get drink or salt reminders.
