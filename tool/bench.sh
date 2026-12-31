#!/usr/bin/env bash
# What it costs to build rows, with this checkout of Featherline next to
# versions already published, on this machine.
#
#   tool/bench.sh [version ...]        tool/bench.sh 0.6.1 0.5.8
#
# With no versions: 0.6.1 (components built from primitives) and 0.5.8
# (before they were). Each is run in turn, three rounds, and the middle
# round is what is shown; a round takes about a minute a version.
# FLUTTER names the command to use, as in FLUTTER="fvm flutter".
# ROUNDS=5 takes five rounds. The table also goes to $GITHUB_STEP_SUMMARY.
set -euo pipefail

FLUTTER="${FLUTTER:-flutter}"
ROUNDS="${ROUNDS:-3}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

if [ "$#" -gt 0 ]; then VERSIONS=("$@"); else VERSIONS=(0.6.1 0.5.8); fi
SIDES=(here "${VERSIONS[@]}")

for side in "${SIDES[@]}"; do
  dir="$WORK/$side"
  mkdir -p "$dir/test"
  cp "$ROOT/tool/bench/build_bench.dart" "$dir/test/build_bench_test.dart"
  if [ "$side" = here ]; then
    depends="    path: $ROOT/packages/featherline"
  else
    depends="    hosted: https://pub.dev
    version: $side"
  fi
  cat > "$dir/pubspec.yaml" <<YAML
name: featherline_bench
publish_to: none
environment:
  sdk: ^3.13.0
dependencies:
  flutter:
    sdk: flutter
  featherline:
$depends
dev_dependencies:
  flutter_test:
    sdk: flutter
YAML
  (cd "$dir" && $FLUTTER pub get > "$WORK/$side-get.log" 2>&1) || { echo "Could not get featherline $side:"; tail -n 15 "$WORK/$side-get.log"; exit 1; }
done

for round in $(seq 1 "$ROUNDS"); do
  for side in "${SIDES[@]}"; do
    printf 'round %s, %s\n' "$round" "$side" >&2
    if ! (cd "$WORK/$side" && $FLUTTER test test/build_bench_test.dart > "$WORK/$side-$round.log" 2>&1); then
      echo "The bench failed for $side:"; tail -n 30 "$WORK/$side-$round.log"; exit 1
    fi
    grep -h '^BENCH ' "$WORK/$side-$round.log" | sed "s/^BENCH /$side /" >> "$WORK/all.txt"
  done
done

python3 "$ROOT/tool/bench_report.py" "$WORK/all.txt" "${SIDES[@]}" | tee -a "${GITHUB_STEP_SUMMARY:-/dev/null}"
