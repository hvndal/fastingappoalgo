# EmberState motion spec

**Feel:** a small, honest pixel instrument for something health-related: hard-edged, quiet, quick, and never cheering you on.

Evidence: opened briefly several times a day to read one number or press one of two keys; long fasts and dry fasts carry real risk; pixel art, hard-edged cells, hardware-style keys. Seriousness and frequency outrank the playful art: **Quiet** timing, no bounce, short travel.

**Motion idea: the pixel change-over.** Cells swap in the fixed 8 x 8 order the stage art already morphs in (`Morph.threshold`). The home art changes this way slowly, over hours; we reuse it quickly at one moment: the unlit logs becoming the fire and back. The boot dissolve already uses it. Nowhere else.

## Ground rules

- "I ate", "Not eating", safety text and warnings are never delayed. State commits on the tap; motion follows it. Buttons work from the first frame.
- Nothing celebrates fasting. No fanfare on stage changes. On 24h+, dry fasts, warnings, safety and religious screens: no dither, hop, bob or new movement.
- Reduce Motion: every movement becomes a 200 ms fade (`emberTransition`, `emberChangeover`, `EmberPressStyle` do it for you). A fade animation alone still moves things that change position.
- Haptics obey the Haptics setting. Sounds obey the sounds setting (off by default).
- Tokens (`Shared/UI/Motion.swift`): press 120, exit 160, fade 200, move 240, change-over 300 ms; walk 6 x 58 ms. No staggers.

## Today

- **Motion:** boot (about 1.4 s plus a 0.2 s fade, **every cold launch**); 2-frame sprite flicker (0.45 s, stops for Reduce Motion and Always-On); Ember's stepped slide, bob, hop and drag spring-back; key sink; hold-to-end fill; home dim behind the hold sheet; system sheets, pushes and toggles.
- **Haptics:** start heavy, end medium; drag light / selection / soft; hold ticks; boot soft. The watch plays `.start`, `.stop`, `.click` without checking a setting.
- **Sound:** start (rising), end (falling), stage change (rising three notes, **including at 24h**), boot (four notes).
- **Silent switch: respected.** `Chiptune.play` sets the `.ambient` category, so the switch mutes it and other audio keeps playing.
- **Boot against the skill:** too long (limit about 900 ms) and too often (full only on first open). It also covers a 24h+ caution card and eats the first tap.

## A. Home, root, boot (App/Views/Home, MainView, RootOverlays, BootView, App/Sound, Shared/UI)

| Moment: trigger | What moves | Timing | Haptic / sound | Reduce Motion | File |
|---|---|---|---|---|---|
| Everyday cold launch | Nothing. Home at once | 0 | none | same | RootOverlays: remove the boot overlay |
| First-ever open (onboarding) | Boot, played at double speed (pass `elapsed * 2` to `picture`), then fade; tap still skips | 700 + 200 ms; haptic and sound at 450 | soft / boot notes if sounds on | still wordmark 600 ms, fade 200 | BootView (OnboardingView overlay is unchanged) |
| Start / stop (either key, drag, Siri, watch) | Fire station: `.emberChangeover(model.isFasting, cell: 6 * scale, animated: !model.isDry && !model.asks)`, so stage changes never dither. Ending looks the same whatever the length | 300 ms, alongside Ember | see next rows | fade | PathSwitch |
| Ember arrives | Existing 6-step slide. No bob when dry or `asks` | 348 ms | medium both ways (start no longer heavier) / existing start and end blips | fade at the new place, 200 ms | PathSwitch, Sound (`Haptics.flip`) |
| Tap the current place | Existing hop; none when dry or `asks` | 120 ms | existing light | none | PathSwitch |
| Drag, cross middle, let go early | Unchanged; spring-back uses `EmberMotion.settle` | 300 ms | existing light, selection, soft | follows finger; snaps back | PathSwitch |
| Art flicker | Station and soup pot hold still when dry or `asks` (the watch too, see C) | n/a | none | still (already) | PathSwitch (`animated:`) |
| Start / stop: readout | Big numeral, eyebrow and since-line cross-fade, keyed on `isFasting` only. Caution card, chip and undo link appear at once | 200 ms | none | same | HomeView, LargeTextHome |
| Stage change while open | Nothing extra | 0 | **one quiet note** (659 Hz) instead of three rising; **none when `isLong` or the new phase is `.deep`**, none when dry (already) | same | HomeView |
| Press: gear, status chip, large-text place rows | `EmberPressStyle()` | 0 down, 120 up | none | dim | HomeParts, StatusChip, LargeTextHome |
| Undo, "End today's fast?", break-fast screen | No change (break-fast appears at once) | n/a | as now | n/a | MainView, RootOverlays |
| Long-fast hold sheet and its dim | **Unchanged** | as now | as now | as now | LongFastSheet, MainView |

## B. Other screens (other App/Views, App/Religious, App/Store UI, App/Wallpaper)

| Moment: trigger | What moves | Timing | Haptic / sound | Reduce Motion | File |
|---|---|---|---|---|---|
| Onboarding page change | New page fades in (`.id(page)` + `emberTransition()`). **The safety page appears at once.** Dots resize | 200 ms; dots 240 | none | fade; dots jump (no animation) | OnboardingView |
| "I have read this" | `.contentTransition(.symbolEffect(.replace))` | system | none | none (plain swap) | OnboardingView |
| "I ate" from a sheet | No motion; add the end haptic and blip home uses, only when it really ends (not on the dry early-end question) | 0 | `Haptics.flip(on: false)` / end blip. Not on the hold path | same | EndFastButton |
| "How sure is this?" | Text fades in | 200 ms | none | same | RightNowSheet |
| Purchase: working | Wording already says it ("PURCHASING…", "RESTORING…"). No spinner | n/a | none | same | UnlockView |
| Purchase: unlocked, restored, failed | Notice card and headline fade. No celebration | 200 ms | `.sensoryFeedback` success or error, gated by `EmberMotion.hapticsEnabled`; no sound | same | UnlockView |
| Notifications-off card; "NO PINGS YET"; ping add, remove, move | Fade; list closes the gap (`emberAnimation(value: hours)`) | 240 ms | none | `.animation(nil, value:)` for the list | PingsView |
| Wallpaper preview rendered (empty until then) | Fades in | 200 ms | none | same | Wallpaper |
| Location reading, failed, denied; no city match | Failed and denied cards fade. "READING…" stays as words. Search results never animate | 200 ms | none, no shake | same | ReligiousLocationViews |
| Religious screens, keys, moments (iftar, nightfall, fast ended) | **Nothing new.** Existing key sink, system push, candle and lantern flicker | as now | as now | as now | ReligiousActiveView and others |
| Press: card rows in Settings and Styles (optional) | `EmberPressStyle()` in place of `.plain` | 0 / 120 | none | dim | SettingsView, PresetsView |

## C. Widgets and Watch

Widgets and Live Activities run **only system animations between updates**. No timelines, no custom shapes, no dither there; the frames of a sprite do not flicker. Timer text and timer progress views run by themselves. Always-On does not animate.

| Moment: trigger | What moves | Timing | Haptic / sound | Reduce Motion | File |
|---|---|---|---|---|---|
| Widget button tapped, waiting for reload | `.invalidatableContent()` (iOS 17) on the art, value and eyebrow | system | system | system | EmberSwitchWidget |
| New timeline entry or activity update | `.contentTransition(.opacity)` on eyebrow and line; art `.id(rows)` + `.transition(.opacity)`. Warning state: `.identity` | system | none | opacity only, so safe | EmberWidgets, EmberLiveActivity |
| Control toggle | System only | system | system | system | EmberControl (no change) |
| Watch: start / stop art | Station `.emberChangeover(snapshot.isFasting, cell: 2 * s, animated:)`; `false` when dry or long | 300 ms | existing | fade | Watch/HomeView |
| Watch: Ember walks | Existing steps. **Fix:** Reduce Motion currently still slides; use `.id(x)` + `.transition(.opacity)` | 348 ms / 200 ms fade | none | fade | Watch/HomeView |
| Watch: flicker when dry or long | Station and soup pot hold still | n/a | none | still | Watch/HomeView |
| Watch: haptics | Gate the `WKInterfaceDevice` calls with `EmberMotion.hapticsEnabled` | n/a | `.start`, `.stop`, `.click` | n/a | WatchModel |
| Watch: sheets, undo screens, stop and hold screens | System only; nothing added | system | as now | system | Watch/ScreenView |

## Deliberately still

The big numeral ticking, the trail, sky, sun and hills, stage name changes, the hour counter in Custom fast, style selection, caution and warning cards, the 24h hold guard, BackdateView's hold-to-change prompt, break-fast and help screens. No confetti, shine, shake, parallax or staggered arrivals anywhere.

## Changed from the skill's defaults

- **Logo zoom-through:** kept the existing pixel boot, first open only; skipped afterwards (frequent, sometimes urgent).
- **Press shrinks to 0.96:** keys sink instead, as this app's buttons already do.
- **Sliding onboarding:** pages fade; they are driven by a button and include safety text.
- **Skeletons, spinners, toasts:** nothing loads long enough; words already say it.
- **Error shake, success tick, celebration:** none; no input fields can fail, and buying or fasting is not celebrated.

## Open

- The watch never receives the iPhone's Haptics switch; syncing it is a data change, not done here.
- SwiftUI compiles only in CI; timings have not been seen on a device.
