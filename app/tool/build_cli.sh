#!/usr/bin/env bash
# Builds the command line (bin/sidekick.dart) for the machine it runs on,
# from app/:  tool/build_cli.sh 5.2.0   →  build/cli/bundle/bin/sidekick[.exe]
# One file, no Flutter and no other files needed. `dart build`, not `dart
# compile`: a plugin of the app has a build hook.
set -euo pipefail
V="$1"
VERSION=lib/cli/version.dart
cp "$VERSION" "$VERSION.saved"
trap 'mv "$VERSION.saved" "$VERSION"' EXIT
sed -i.bak "s/^const cliVersion = .*/const cliVersion = '$V';/" "$VERSION" && rm -f "$VERSION.bak"
dart build cli -t bin/sidekick.dart -o build/cli
OUT=build/cli/bundle/bin/sidekick
if [ -f "$OUT.exe" ]; then OUT="$OUT.exe"; fi
test "$("./$OUT" --version | tr -d '\r')" = "sidekick $V"
