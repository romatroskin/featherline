#!/usr/bin/env bash
# Measures both sides of examples/compare on a device: app size, start-up
# and frame times. What it writes is put together by tool/measure_report.py.
#
#   tool/measure.sh <device id> [start-up runs] [journey runs]
#
# The two sides are run in turn, and which goes first changes each round,
# so a phone that is warm or busy for a while affects both alike.
# <device id> is from `flutter devices`: a phone, or an Android emulator.
# The iOS simulator cannot be used: it runs debug builds only.
# FLUTTER names the command to use, as in FLUTTER="fvm flutter".
# 0 start-up runs leaves start-up out: tool/measure.sh <device id> 0 3.
# IOS_SIZE=1 also builds the iOS app, unsigned, for its size.
set -euo pipefail

DEVICE="${1:?Usage: tool/measure.sh <device id> [start-up runs] [journey runs]   (ids: flutter devices)}"
RUNS="${2:-10}"
JOURNEYS="${3:-3}"
FLUTTER="${FLUTTER:-flutter}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/build/measure"
rm -rf "$OUT"
mkdir -p "$OUT"

bytes() { stat -f%z "$1" 2>/dev/null || stat -c%s "$1"; }

# Runs a command with its output in a log, and gives up after a time: a
# device that cannot be reached would otherwise wait for ever in silence.
#   limited <seconds> <log> <command...>
limited() {
  local seconds="$1" log="$2"
  shift 2
  "$@" >> "$log" 2>&1 &
  local pid=$!
  ( sleep "$seconds"; pkill -P "$pid" 2>/dev/null; kill "$pid" 2>/dev/null ) &
  local watch=$!
  local status=0
  wait "$pid" 2>/dev/null || status=$?
  kill "$watch" 2>/dev/null || true
  wait "$watch" 2>/dev/null || true
  if [ "$status" != 0 ]; then
    echo
    echo "Stopped: this step failed or took more than $seconds seconds. The end of $log:"
    tail -n 12 "$log" | sed 's/^/    /'
    if grep -q "Waited for\|Expected:" "$log"; then
      echo
      echo "What the test said:"
      grep "Waited for\|Expected:\|Actual:\|Which:" "$log" | sed 's/^flutter: */    /' | head -n 6
    fi
    if grep -q "connect to the VM Service" "$log"; then
      echo
      echo "The computer could not talk to the app on the device. With an iPhone"
      echo "over Wi-Fi this is usual: connect it with a cable and run this again."
    fi
    exit 1
  fi
}

$FLUTTER --version --machine > "$OUT/flutter.json"
echo "$DEVICE" > "$OUT/device.txt"
$FLUTTER devices --machine > "$OUT/devices.json" 2>/dev/null || true
if $FLUTTER devices 2>/dev/null | grep -F "$DEVICE" | grep -qi "wireless"; then
  echo "Note: $DEVICE is connected over Wi-Fi. Measuring needs to talk to the app"
  echo "      while it runs, which often fails without a cable. If a step stops,"
  echo "      connect the device with a cable and run this again."
fi

for side in featherline classic; do
  cd "$ROOT/examples/compare/$side"
  echo "== $side: getting ready"

  # The folders a build needs, made once; they are not kept in the repository.
  if [ ! -d android ]; then
    before="$(ls -A; ls test)"
    $FLUTTER create --platforms=android,ios --project-name "compare_$side" --org dev.puffpuff . > "$OUT/$side-create.log" 2>&1
    # `flutter create` also leaves a README, lints and a sample test: only
    # the two platform folders are wanted.
    for made in $(ls -A) $(ls test | sed 's#^#test/#'); do
      case "$made" in android|ios|test) continue ;; esac
      echo "$before" | grep -qx "$(basename "$made")" || rm -rf "$made"
    done
    # The same Android level on both sides; a plugin Featherline uses asks for it.
    sed -i.bak 's/compileSdk = flutter.compileSdkVersion/compileSdk = 37/' android/app/build.gradle.kts && rm -f android/app/build.gradle.kts.bak
  fi

  echo "   size"
  $FLUTTER build apk --release --target-platform android-arm64 > "$OUT/$side-apk.log" 2>&1
  bytes build/app/outputs/flutter-apk/app-release.apk > "$OUT/$side-apk-bytes.txt"
  if [ "${IOS_SIZE:-0}" = 1 ]; then
    $FLUTTER build ios --release --no-codesign > "$OUT/$side-ios.log" 2>&1
    du -sk build/ios/iphoneos/Runner.app | cut -f1 > "$OUT/$side-ios-kb.txt"
  fi

  # The first start after an install is slower than every later one, so
  # one start is made here and not counted.
  if [ "$RUNS" -gt 0 ]; then
    echo "   a first start, not counted"
    limited 420 "$OUT/$side-startup.log" $FLUTTER run --profile --trace-startup -d "$DEVICE" -t integration_test/bench_main.dart
  fi
done

# Which side goes first in a round: one on odd rounds, the other on even.
order() { if [ $(($1 % 2)) = 1 ]; then echo "featherline classic"; else echo "classic featherline"; fi; }

# Counted with a loop of its own: `seq 1 0` counts down on a Mac.
rounds() { local n=1; while [ "$n" -le "$1" ]; do echo "$n"; n=$((n + 1)); done; }

echo "== start-up, $RUNS rounds, the two sides in turn"
for n in $(rounds "$RUNS"); do
  printf "   round %s:" "$n"
  for side in $(order "$n"); do
    cd "$ROOT/examples/compare/$side"
    rm -f build/start_up_info.json
    limited 420 "$OUT/$side-startup.log" $FLUTTER run --profile --trace-startup -d "$DEVICE" -t integration_test/bench_main.dart
    cp build/start_up_info.json "$OUT/$side-startup-$n.json"
    printf " %s" "$side"
  done
  echo
done

echo "== the journey, $JOURNEYS rounds, the two sides in turn"
for n in $(rounds "$JOURNEYS"); do
  printf "   round %s:" "$n"
  for side in $(order "$n"); do
    cd "$ROOT/examples/compare/$side"
    rm -rf build/measure
    limited 900 "$OUT/$side-frames.log" $FLUTTER drive --profile -d "$DEVICE" \
      --driver=test_driver/perf_driver.dart --target=integration_test/perf_test.dart
    cp build/measure/perf.json "$OUT/$side-frames-$n.json"
    printf " %s" "$side"
  done
  echo
done

cd "$ROOT"
python3 tool/measure_report.py
