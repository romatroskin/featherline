#!/bin/sh
# Builds the Kites website as the demonstration served with the docs, at
# featherline.puffpuff.dev/kites, into site/public/kites.
#
#   examples/kites/tool/demo.sh            # from the repository's root
#   DART="fvm dart" examples/kites/tool/demo.sh
#
# The pages are written for the address /kites, and the app is compiled
# with the stand-in server inside it, since nothing is behind the
# demonstration: an order placed there is answered by the page itself.
# Run it when the example or featherline_html changes, and commit what it
# writes: the docs site is built where there is no Dart.
set -e
root="$(cd "$(dirname "$0")/../../.." && pwd)"
out="$root/site/public/kites"
dart="${DART:-dart}"
cd "$root/examples/kites"
rm -rf "$out"
mkdir -p "$out"
$dart run featherline_html:site tool/site.dart "$out" --base=/kites --url=https://featherline.puffpuff.dev
$dart run featherline_html:site --js web/main.dart "$out/app.js" -Dbase=/kites -Ddemo=true
# What a browser does not need, and a robots.txt that would say nothing
# from a folder.
rm -f "$out/app.js.map" "$out/app.js.deps" "$out/robots.txt"
# No map to point at.
sed -i.bak '/^\/\/# sourceMappingURL=/d' "$out/app.js" && rm -f "$out/app.js.bak"
echo "Written to $out"
