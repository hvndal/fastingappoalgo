EMBERSTATE HOME v2 (revised): BUILD SPEC (SwiftUI, iOS 17+). Figma file 8PU1tEJfdTCfnJ02zdP6wT, page 33:459.

0. SCOPE IN CODE (file and type names carried over from the previous spec; not re-checked against the repo in this review)
- Replace MainView's ScrollView stack and PowerSwitch with a full-bleed, non-scrolling ZStack: SkyWorldCanvas, TrailCanvas, header, readout, PathSwitch, footer.
- Suggested files: App/Views/Home/{SkyWorldCanvas, TrailCanvas, PathSwitch, StatusChip, LongFastSheet}.swift and Shared/Core/SkyPhase.swift (pure, unit-tested).
- Reuse PixelGrid, SpriteData, Morph, Solar, PhaseEngine, FastController, Haptics.
- Caption on this screen is exactly "Estimated from time only. Not medical advice." (differs from current EmberText.disclaimer).
- Project was iPhone only with no watch target; iPad and Watch layouts need those added.
- New art for SpriteData, copied from Figma: soup pot (Pixel/Soup pot), unlit logs (41:1502), caution lamp (41:1507).

1. LAYOUT, iPhone portrait 402x874 (pt), top to bottom
- Status bar 0-62.
- Header y62 h56: "EMBERSTATE" (Silkscreen Bold) x20; settings button 44x44 right, card fill, radius 12.
- Eyebrow y120 x22: Silkscreen 11, "SINCE LAST MEAL" / "TIMER OFF" / "UNTIL IFTAR".
- Elapsed y132 h96 x20: Sofia Sans Extra Condensed ExtraBold 96, H:MM. Idle: "Eating".
- Since row y228: Instrument Sans SemiBold 16 "since 9:40 PM", underlined "Edit" in 44x44 (opens BackdateView). Idle: "Enjoy your meal." with no Edit.
- Status chip y268 h44 x20: card fill, 2pt ink border, 10x10 stage swatch, name (Silkscreen Bold 12), hour window (Silkscreen 11, muted #6E6258), chevron. Opens the Right now sheet (existing copy, "How sure is this?", "When to stop").
- Stage line y318: Instrument Sans 14. "Digesting your meal", "Running on stores", "Shifting toward stored fuel", "Ketones usually rising". Idle: "The trail starts when you stop eating."
- At 24h+ the chip AND stage line are replaced by one caution card at y268, x20, w=W-40, card fill, 2pt danger border, padding 12 top / 14 sides, gap 4: header "DEEP · CAUTION · 24H+" (Silkscreen Bold 12, #A32D1B); body "Past 24 hours. Longer is not better. Check with a doctor before fasting this long." (Instrument Sans 14); "When to stop ›" (SemiBold 16, #9C4410, 44pt). Tapping the card outside the link opens the Right now sheet. The existing 72h warning replaces the body text.
- World: hills from y358, grass line y426, trail y448.
- PathSwitch 358x282 at x=(W-358)/2, y=H-108-282 (484).
- Link slot 44pt at y=H-102: idle "I stopped eating earlier"; dry fast "Feeling unwell?". Instrument Sans SemiBold 16, underlined, #FFD873.
- Caption y=H-54: Instrument Sans 12, #E9DCC3, centred. Home indicator area 34pt.

Portrait formula: ctrlY=H-108-282; trailY=ctrlY-36; grassY=trailY-22; hillsTop=grassY-68.

Other sizes (use size classes and available size, not device names):
- 375x812: status 50; readout y104; elapsed 80; control x8 y422; trail 396; grass 378; hills 324; caption y758.
- 440x956: x24; readout y126; control x41 y566; trail 524; grass 500; hills 410; 13pt per hour.
- Duo outer 466x678: header y30; readout y90; elapsed 80; no stage line; control x54 y338; trail 312; grass 294; caption y628. There is no room for the link slot below the control: on portrait heights under 700, "I stopped eating earlier" (44pt) replaces the "Enjoy your meal." row, and "Feeling unwell?" replaces the dry-fast stage line.
- Duo inner 951x669: left column x40 has readout, chip, Right now card (y318, w362); no stage line. Control x545 y338. Trail x476-951. Nothing interactive crosses x463-487.
- iPad 834x1210: readout x48 y124; Right now card at (424,128); PathSwitch scaled 4/3 (477x376) at x178 y740; trail 694; grass 660; hills 540; 18pt per hour.
- Right now card links need 44pt hit areas (contentShape); drawn 19pt tall.
- Duo dimensions come from the brief and were not checked in a simulator.

Watch 208x248:
- Elapsed 48pt centred y14; swatch and stage name y66; ground from y132, grass y126.
- Two tap columns 98x112 at x4 and x106, y86. Object 48x48 at (25,4) in each. No boxes.
- One track across both: x22..186, y138..164, 2pt #968676 border, fill #14110F, 4pt stepped corners. Ember 24x24 at x143 (not eating) or x41 (eating), y139; 4pt-square dashed socket at the other end.
- Labels on the ground: name Silkscreen 11 at y168, effect 11pt at y184 ("you are here" / "tap: stops" / "tap: starts"). Current end #FFD873; other #F6F4EA and #E9DCC3.
- Caption two lines at y208. Tap only, no drag. Past 24h, I ATE opens a confirm screen with hold to end; the Digital Crown never ends a fast.

2. PIXEL RULES
- World cell 6pt. Station objects are 24x24 grid sprites drawn at 144pt (6pt cells). Ember 72pt (3pt cells).
- Canvas, antialiasing off, origins snapped to whole points, one Path per colour, no view per pixel.

3. SKY BY TIME OF DAY (on device; no network, weather or new permission)
- With a stored coordinate (religious city choice) use Solar: dawn = civil dawn (zenith 96) to sunrise+60m; day = sunrise+60m to sunset-60m; sunset = sunset-60m to civil dusk; night = else.
- No coordinate or Solar nil: dawn 05:30-07:30, day 07:30-17:30, sunset 17:30-19:30, night 19:30-05:30.
- Sky bands top to horizon; then far hills / near hills / grass / fog / fog shade:
  dawn B9B4E0, D9C2D6, F2CDBB, FFD873; 8E92A8 / 6E8B3D / 4F7F2A / E9E3EC / C9CCD6
  day 92C4F4, A9D3F7, C7E5F8, E3FCFF; 6E8B3D / 4F7F2A / 306230 / E3EAF0 / C9CCD6
  sunset 3A3D72, 565A9A, A8462A, E8742F; 5E3A4E / 3D3632 / 3F5A2C / B9AFC6 / 8E92A8
  night 14132B, 1F2048, 2E3060, 3A3D72; 262850 / 1D2A33 / 223A30 / 6E7292 / 52567A
- Dark appearance (sunset and night unchanged):
  dayDark 17314F, 1E3D60, 2A4E70, 3C6484; 2F4A38 / 243E2A / 1F3A24 / 7E94A8 / 5C7288
  dawnDark 2A2850, 453A62, 6E4A5A, A8684A; 3A3D62 / 2F4030 / 2C4A2A / 8A82A0 / 6A6488
- Text on sky: 1F1C1A for light dawn and day; F6F4EA for sunset, night and dark palettes.
- Top band stays solid down to hillsTop-12 so text sits on flat colour. The next three bands fill to grassY, each entered through 4 rows of 4x4 Bayer dither.
- Sun: 60pt pixel disc with 24pt glint at x about W-102, never behind the readout. Day: y=readoutY+24, 8 rays, two clouds. Dawn and sunset: y=hillsTop-48. Night: crescent moon at readoutY+18 (decorative); 3-6pt stars (about 46 night, 22 sunset), none behind text.
- Ground (all skies): 12pt grass, earth 3D3632 dithering to 2B2623 at trailY+90 and 1F1C1A at ctrlBottom-48; pebbles 7A6B5F 55%. Exclude any pebble within 6pt of text or 4pt of the track.
- TimelineView(.everyMinute); change palette only at a boundary.

4. TRAIL AND FOG
- nowX=round6(trailLeft+0.66*trailWidth) (264 at 402). NOW never moves; history scrolls left.
- x(h)=nowX-(elapsed-h)*pph; pph 12 (13 at 440 and 466, 18 on iPad).
- Track 6pt high, clipped at left edge: 0-5 E8A33D, 5-12 C4603F, 12-18 EF7B2D, 18-24 2FD4E8, 24+ C9CCD6.
- Posts 6x12 only at reached boundaries (0, 5, 12, 18, 24; heavy carbs move 12, 18, 24 by +3h). Labels Silkscreen 11 F6F4EA at trailY+12; hide within 44pt left of NOW or off screen.
- NOW: 3x30 pole, ember pennant 15x12, label "NOW".
- Fog: x from nowX+12 to the right edge; y grassY-48 to trailY+30; 6pt cells. cov=min(1,(x-fromX)/90); wave=0.12*sin((x+2y)/17); edge 0.3 top 2 rows, 0.6 next 2, 0.55 bottom 2, else 1. Fill when (bayer4+0.5)/16 < (cov+wave)*edge. Alternate fog and shade in wavy 3-row bands.
- Nothing is drawn or named ahead of NOW: no end marker, percentage, countdown or 24h preview. Static in all modes.
- Idle: no fog or NOW; dashed 6x3 path every 18pt at trailY. Ending a fast clears the trail; no history.

5. PATHSWITCH (358x282, local coordinates): ONE control, not two buttons
- Two tap columns 172x282: left x0 "I ATE", right x186 "NOT EATING". Order never changes. No plaques, borders, fills or shadows around labels.
- Object 144x144 at (column.x+14, 0). Left: soup pot. Right: unlit logs when eating; Morph-blended stage sprite when fasting (frozen spark 18-24h); caution lamp at 24h+; crescent lantern for a dry fast.
- Lever track (behind everything): stepped pill x44..314, y148..228; corners step twice by 6pt; fill #14110F; 3pt inner border #968676. No footpath stones.
- Empty socket, at the end Ember is not on: centre (86,188) or (272,188). Eight 6pt squares, top-left offsets from centre: (-12,-24) (+6,-24) (-24,-12) (+18,-12) (-24,+6) (+18,+6) (-12,+18) (+6,+18). Colour #968676.
- Chevrons 9x15 at x161/175/189 y171, pointing to the other end, opacity 1 / 0.65 / 0.35 stepping toward the destination.
- Ember 72x72 at y146; x=50 eating, x=236 not eating. Face: eating or FED full, SETTLING calm, FAT BURN busy, KETOSIS calm (no sparkle), DEEP sleepy, dry calm.
- Labels, centred on each column: name Silkscreen Bold 16 at y234; effect Instrument Sans 12 at y256.
  Current: both #FFD873, effect "you are here", plus a 48x4 #E8742F bar at y272.
  Other: name #F6F4EA, effect #E9DCC3: "tap to stop timer" (left) / "tap to start timer" (right); dry left "tap if ate or drank".
  Ask (left at 24h+): effect "tap: asks first" #FF957C, socket #FF957C.
  Pressed: object moves +3; stepped light pool behind it (#FFD873 22%; rects relative to column: (50,6,72,12) (32,18,108,18) (20,36,132,72) (32,108,108,18) (50,126,72,12)); socket #F6F4EA; name #FFD873, effect "release to choose" #F6F4EA.
  Dragging: chevrons hidden; both ends show sockets (target #FFD873); target effect "let go here" with light pool; origin "or slide back".

Gestures
- Tap anywhere in the other column: choose it.
- Tap the current column: no change; Ember hops 3pt once.
- DragGesture(minimumDistance: 10) starting anywhere on the switch: Ember follows the finger, x clamped 50...236, lifts to y134 with a shadow and 3-6pt #FFD873 trail squares. Commit only on release when Ember is past x=143 toward the other end, or predictedEndTranslation is. Otherwise, or if the drag strays more than 80pt vertically, spring back with no change.
- Add .defersSystemGestures(on: .bottom) only if device testing shows conflicts.

Motion
- On commit Ember slides along the track in 6 discrete steps over 0.35s with a 2-frame bob, then label states swap.
- Idle arrival at the pot is the rest point: chip "REST POINT · EATING", no celebration.
- Sprite flicker 0.45s.

Haptics
- Touch down: light impact. Crossing midpoint while dragging: selection tick. Commit: existing flip (heavy to start, medium to end). Spring back: soft impact. Hold to end: rigid ticks at 25/50/75%, medium on completion; no success haptic.
- Keep existing chiptune behind the sounds setting.

Not drawn: after ending under 24h, show "Undo" for 8s in the link slot, restoring the old start time.

6. ENDING A FAST OF 24h OR MORE (elapsed >= 24h regardless of carb offset)
- Tap or drag on I ATE only presents the sheet; Ember stays at the fire end.
- Scrim black 60%. Bottom sheet: card fill, top radius 24, padding 20/20/40, gap 12, grabber 36x6.
- Title "End this long fast?" (Display 30).
- Body "30h since your last meal. Start light: broth or eggs before a heavy meal. If you feel faint, confused or very unwell, get medical help."
- Hold button 362x56: ember fill, 3pt border, "HOLD TO END · I ATE". Pixel-stepped fill #A8462A at 30% advances over 1.2s. Release early or move more than 20pt off cancels.
- Hint "Press and hold. Letting go early cancels." Secondary 52pt "Go back"; swipe down also goes back.
- Single or double tap on the hold button does nothing.
- VoiceOver, Switch Control, Voice Control: one accessibilityAction "End fast, I ate".
- Same rule on every route, through one FastController guard: EndFastIntent (Siri, Shortcuts) must requestConfirmation or open the sheet; ToggleFastIntent (Control Center, Action button) value=false at 24h+ must not end it; same for widgets, Live Activity, Watch.

7. DRY RELIGIOUS FAST (preset.isDry)
- Eyebrow "UNTIL IFTAR" (tradition's own word elsewhere); big H:MM remaining; "Sunset 18:24 · sample times" (show real computed time and city, keep a confirm-locally note).
- Chip "DRY FAST · NO WATER" (swatch 6568AD). Line "9h since dawn. No drink reminders."
- Trail: dawn post x42 ("DAWN 05:12"), sunset x354 with 48pt lantern and time on a 80x16 earth backing; walked part 8FC4F5; NOW placed proportionally; fog beyond NOW.
- No stage sprite, stage names, electrolyte, water or salt prompts.
- "Feeling unwell?" opens the existing sheet. Caption "Sample times. Confirm locally. Not medical advice."
- I ATE before sunset uses the existing R09 confirmation.

8. ACCESSIBILITY
- World, fog, track, sockets, chevrons, Ember are accessibilityHidden.
- The switch is exactly two elements: "I ate" and "Not eating", .isSelected on the current one. Hints "Stops the timer" / "Starts the timer"; at 24h+ "Asks you to confirm".
- Readout: "15 hours since your last meal". Chip is a button: "Fat burn, 12 to 18 hours, estimate. Show details". Trail has no element. Announce changes after commit.
- Order: header, time, edit, chip or caution card, I ate, Not eating, link, caption.
- Current state is shown by Ember position, "you are here" and underline, not colour alone.
- Reduce Motion: no sliding, bob, flicker or hop; 0.15s cross-fade.
- Dynamic Type: relativeTo scaling, cap the big numeral. From accessibility1 up: ScrollView, world cut to a 160pt banner, the two places as full-width rows (48pt object, label, effect, 72pt minimum, growing). Nothing truncates. Not drawn.
- Increase Contrast: flat sky, no dither behind chip or card.
- Targets 44pt+, text 11pt+.
- Always-On / luminance reduced: black background, outline sprite, time and stage only.

9. NOT INCLUDED
No combos, streaks, XP, points, cooldowns, territory, collectibles, goals past 24h, health-benefit claims or celebration for longer fasts.