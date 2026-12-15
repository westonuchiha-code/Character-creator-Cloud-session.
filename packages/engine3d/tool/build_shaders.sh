#!/usr/bin/env bash
# Compiles the GPU renderer's shaders (shaders/) with Flutter's impellerc
# and writes the bundle into lib/src/gpu/shader_bundle.g.dart, so apps
# need no build hook or asset for it. Run after changing a shader:
#
#   packages/engine3d/tool/build_shaders.sh
#
# The bundle is tied to the Flutter version that made it (3.50.1): run it
# again after a Flutter upgrade.
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
flutter_bin="$(dirname "$(readlink -f "$(command -v flutter)")")"
impellerc=""
for d in linux-x64 windows-x64 darwin-x64; do
  for f in "$flutter_bin/cache/artifacts/engine/$d/impellerc" \
           "$flutter_bin/cache/artifacts/engine/$d/impellerc.exe"; do
    if [ -x "$f" ]; then impellerc="$f"; break 2; fi
  done
done
if [ -z "$impellerc" ]; then
  echo "impellerc not found (run 'flutter precache' first)" >&2
  exit 1
fi
lib="$(dirname "$impellerc")/shader_lib"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cd "$here/shaders"
"$impellerc" --sl="$tmp/engine3d.shaderbundle" \
  --shader-bundle="$(tr -d '\n' < engine3d.shaderbundle.json)" \
  --include=. --include="$lib"
out="$here/lib/src/gpu/shader_bundle.g.dart"
{
  echo '// Made by tool/build_shaders.sh from shaders/: do not edit.'
  echo '// The GPU renderer'"'"'s compiled shaders (impellerc shader bundle).'
  echo
  echo 'const shaderBundleBase64 ='
  base64 -w 72 "$tmp/engine3d.shaderbundle" | sed "s/.*/    '&'/"
  echo '    ;'
} > "$out"
dart format "$out" > /dev/null
echo "wrote $out ($(wc -c < "$tmp/engine3d.shaderbundle") bytes)"
