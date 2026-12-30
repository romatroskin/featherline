#!/usr/bin/env bash
# Measures both sides of examples/compare on a device: app size, start-up
# and frame times. What it writes is put together by tool/measure_report.py.
#
#   tool/measure.sh <device id> [runs]
#
# <device id> is from `flutter devices`: a phone, or an Android emulator.
# The iOS simulator cannot be used: it runs debug builds only.
# FLUTTER names the command to use, as in FLUTTER="fvm flutter".
# IOS_SIZE=1 also builds the iOS app, unsigned, for its size.
set -euo pipefail

DEVICE="${1:?Usage: tool/measure.sh <device id> [runs]   (ids: flutter devices)}"
RUNS="${2:-5}"
FLUTTER="${FLUTTER:-flutter}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/build/measure"
rm -rf "$OUT"
mkdir -p "$OUT"

bytes() { stat -f%z "$1" 2>/dev/null || stat -c%s "$1"; }

$FLUTTER --version --machine > "$OUT/flutter.json"
echo "$DEVICE" > "$OUT/device.txt"
$FLUTTER devices --machine > "$OUT/devices.json" 2>/dev/null || true

for side in featherline classic; do
  cd "$ROOT/examples/compare/$side"
  echo "== $side"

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

  echo "   start-up, $RUNS times"
  for n in $(seq 1 "$RUNS"); do
    rm -f build/start_up_info.json
    $FLUTTER run --profile --trace-startup -d "$DEVICE" -t integration_test/bench_main.dart >> "$OUT/$side-startup.log" 2>&1
    cp build/start_up_info.json "$OUT/$side-startup-$n.json"
  done

  echo "   frames"
  rm -rf build/measure
  $FLUTTER drive --profile -d "$DEVICE" --driver=test_driver/perf_driver.dart \
    --target=integration_test/perf_test.dart > "$OUT/$side-frames.log" 2>&1
  cp build/measure/perf.json "$OUT/$side-frames.json"
done

cd "$ROOT"
python3 tool/measure_report.py
