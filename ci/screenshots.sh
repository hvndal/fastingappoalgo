#!/bin/bash
# Boots simulators, installs the debug build and saves screenshots of the demo states
# (see Shared/System/Demo.swift). Usage: ci/screenshots.sh <derived data> <output folder>
set -uo pipefail
derived="$1"
out="$2"
mkdir -p "$out"
report="$out/report.txt"
: > "$report"
app="$derived/Build/Products/Debug-iphonesimulator/EmberState.app"
watch_app="$derived/Build/Products/Debug-watchsimulator/EmberWatch.app"
bundle=com.hvndal.emberstate
failed=0

# The first available device whose name matches, newest runtime first.
pick() {
    xcrun simctl list devices available -j | python3 -c '
import json, re, sys
platform, names = sys.argv[1], sys.argv[2:]
runtimes = json.load(sys.stdin)["devices"]
def version(key):
    return [int(n) for n in re.findall(r"\d+", key.rsplit(".", 1)[-1])]
keys = sorted((k for k in runtimes if "." + platform + "-" in k), key=version, reverse=True)
for pattern in names:
    for key in keys:
        for device in runtimes[key]:
            if re.match(pattern, device["name"]):
                print(device["udid"]); sys.exit(0)
' "$@"
}

boot() {
    xcrun simctl boot "$1" 2>/dev/null
    xcrun simctl bootstatus "$1" -b >/dev/null
}

# shot <udid> <bundle> <name> [launch arguments...]
shot() {
    local udid="$1" id="$2" name="$3"
    shift 3
    xcrun simctl terminate "$udid" "$id" >/dev/null 2>&1
    if ! xcrun simctl launch "$udid" "$id" "$@" >/dev/null; then
        echo "$name: launch failed" >> "$report"
        failed=1
        return
    fi
    sleep 6
    xcrun simctl io "$udid" screenshot "$out/$name.png" >/dev/null 2>&1
    # Read the whole list first: grep -q on a pipe fails under pipefail even when it matches.
    local running
    running=$(xcrun simctl spawn "$udid" launchctl list)
    if grep -q "$id" <<<"$running"; then
        echo "$name: ok" >> "$report"
    else
        echo "$name: NOT RUNNING (crashed?)" >> "$report"
        failed=1
    fi
}

# record <udid> <name> <seconds> [launch arguments...]
# A short screen recording. A failed one is noted in the report and never fails the job.
record() {
    local udid="$1" name="$2" seconds="$3"
    shift 3
    mkdir -p "$out/motion"
    local file="$out/motion/$name.mp4" log="$out/motion/$name.log"
    xcrun simctl terminate "$udid" $bundle >/dev/null 2>&1
    xcrun simctl io "$udid" recordVideo --codec=h264 --force "$file" >"$log" 2>&1 &
    local recorder=$!
    for _ in $(seq 40); do
        grep -q "Recording started" "$log" && break
        sleep 0.25
    done
    xcrun simctl launch "$udid" $bundle "$@" >/dev/null || echo "$name: launch failed (recording)" >> "$report"
    sleep "$seconds"
    kill -INT $recorder 2>/dev/null
    # SIGINT makes it finish the file. Give it time, then stop waiting.
    for _ in $(seq 60); do
        kill -0 $recorder 2>/dev/null || break
        sleep 0.5
    done
    kill -9 $recorder 2>/dev/null
    wait $recorder 2>/dev/null
    if [ -s "$file" ]; then
        echo "$name: recorded" >> "$report"
        rm -f "$log"
    else
        echo "$name: recording failed" >> "$report"
    fi
}

phone=$(pick iOS 'iPhone 17 Pro$' 'iPhone 17$' 'iPhone 16 Pro$' 'iPhone 16$' 'iPhone')
tablet=$(pick iOS 'iPad Pro 11-inch' 'iPad Air 11-inch' 'iPad')
wrist=$(pick watchOS 'Apple Watch Series 1[01] \(46mm\)' 'Apple Watch')
echo "phone=$phone tablet=$tablet watch=$wrist" >> "$report"

if [ -n "$phone" ]; then
    boot "$phone"
    xcrun simctl status_bar "$phone" override --time 9:41 --batteryState charged --batteryLevel 100
    xcrun simctl ui "$phone" appearance light
    xcrun simctl install "$phone" "$app" || failed=1
    # The first launch after an install is slow; its picture is thrown away.
    shot "$phone" $bundle warmup -EmberDemo eating
    rm -f "$out/warmup.png"
    p() { shot "$phone" $bundle "$@"; }
    p home-eating -EmberDemo eating -EmberDemoSky day
    p home-2h -EmberDemo 2h -EmberDemoSky sunset
    p home-9h -EmberDemo 9h -EmberDemoSky dawn
    p home-15h -EmberDemo 15h -EmberDemoSky day
    p home-21h -EmberDemo 21h -EmberDemoSky sunset
    p home-30h -EmberDemo 30h -EmberDemoSky night
    p home-dry -EmberDemo dry -EmberDemoSky day
    p home-ramadan -EmberDemo ramadan -EmberDemoSky day
    p home-jewish -EmberDemo jewish -EmberDemoSky day
    p home-9h-dark -EmberDemo 9h -EmberDemoSky day -appearance dark
    p hold-to-end -EmberDemo 30h -EmberDemoSky night -EmberDemoScreen hold
    p rightnow-9h -EmberDemo 9h -EmberDemoScreen rightnow
    p whentostop -EmberDemo 30h -EmberDemoScreen whentostop
    p backdate -EmberDemo 2h -EmberDemoScreen backdate
    p settings -EmberDemo 9h -EmberDemoScreen settings
    p styles -EmberDemo 9h -EmberDemoScreen styles
    p safety -EmberDemo eating -EmberDemoScreen safety
    p onboarding -EmberDemo onboarding
    p breakfast -EmberDemo eating -EmberDemoScreen breakfast
    p wallpaper -EmberDemo 15h -EmberDemoScreen wallpaper
    p religious-picker -EmberDemo eating -EmberDemoScreen religious
    p religious-ramadan -EmberDemo ramadan -EmberDemoScreen religious
    p religious-jewish -EmberDemo jewish -EmberDemoScreen religious
    p religious-dry -EmberDemo dry -EmberDemoScreen religious
    p religious-unwell -EmberDemo dry -EmberDemoScreen unwell
    xcrun simctl ui "$phone" content_size accessibility-large
    p home-9h-large-text -EmberDemo 9h -EmberDemoSky day
    xcrun simctl ui "$phone" content_size large
    record "$phone" opening 8 -EmberDemo onboarding -EmberDemoMotion boot
    record "$phone" home-motion 18 -EmberDemo eating -EmberDemoMotion home -EmberDemoSky day
    record "$phone" home-dry 7 -EmberDemo dry -EmberDemoSky day
    xcrun simctl spawn "$phone" defaults write com.apple.Accessibility ReduceMotionEnabled -bool true
    record "$phone" home-motion-reduced 18 -EmberDemo eating -EmberDemoMotion home -EmberDemoSky day
    xcrun simctl spawn "$phone" defaults write com.apple.Accessibility ReduceMotionEnabled -bool false
    xcrun simctl shutdown "$phone"
else
    echo "no iPhone simulator" >> "$report"
    failed=1
fi

if [ -n "$tablet" ]; then
    boot "$tablet"
    xcrun simctl status_bar "$tablet" override --time 9:41 --batteryState charged --batteryLevel 100
    xcrun simctl ui "$tablet" appearance light
    xcrun simctl install "$tablet" "$app" || failed=1
    shot "$tablet" $bundle warmup -EmberDemo eating
    rm -f "$out/warmup.png"
    shot "$tablet" $bundle ipad-home-eating -EmberDemo eating -EmberDemoSky day
    shot "$tablet" $bundle ipad-home-15h -EmberDemo 15h -EmberDemoSky sunset
    shot "$tablet" $bundle ipad-home-dry -EmberDemo dry -EmberDemoSky day
    shot "$tablet" $bundle ipad-settings -EmberDemo 9h -EmberDemoScreen settings
    xcrun simctl shutdown "$tablet"
else
    echo "no iPad simulator" >> "$report"
fi

if [ -n "$wrist" ] && [ -d "$watch_app" ]; then
    boot "$wrist"
    if xcrun simctl install "$wrist" "$watch_app" 2>>"$report"; then
        id=$bundle.watchkitapp
        shot "$wrist" $id watch-warmup -EmberDemo eating
        rm -f "$out/watch-warmup.png"
        shot "$wrist" $id watch-eating -EmberDemo eating -EmberDemoSky day
        shot "$wrist" $id watch-9h -EmberDemo 9h -EmberDemoSky day
        shot "$wrist" $id watch-30h -EmberDemo 30h -EmberDemoSky night
        shot "$wrist" $id watch-dry -EmberDemo dry -EmberDemoSky sunset
    else
        echo "watch install failed" >> "$report"
    fi
    xcrun simctl shutdown "$wrist"
else
    echo "no watch simulator or watch app" >> "$report"
fi

mkdir -p "$out/crashes"
cp ~/Library/Logs/DiagnosticReports/Ember* "$out/crashes/" 2>/dev/null
cat "$report"
exit $failed
