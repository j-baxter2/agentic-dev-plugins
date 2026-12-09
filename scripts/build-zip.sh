#!/usr/bin/env sh
# Builds dist/<name>-<version>.zip for people who can't add the marketplace from GitHub.
# The zip holds one folder, <name>-<version>/, with the marketplace manifest, the plugins, the
# README and the licence. Unzipped, that folder is a marketplace Claude Code can add by path
# (see README, "Without GitHub"). <name> and <version> come from .claude-plugin/marketplace.json.
# Needs jq, and zip or Python 3. The leak check runs first, and again on the staged copy.
set -eu
cd "$(dirname "$0")/.."

manifest=.claude-plugin/marketplace.json
command -v jq >/dev/null 2>&1 || { echo "build-zip: jq not found" >&2; exit 1; }
# jq on Windows ends its lines with CRLF, so drop the carriage return.
name=$(jq -r '.name // empty' "$manifest" | tr -d '\r')
version=$(jq -r '.metadata.version // empty' "$manifest" | tr -d '\r')
[ -n "$name" ] && [ -n "$version" ] || { echo "build-zip: $manifest needs name and metadata.version" >&2; exit 1; }
folder="$name-$version"

scripts/check-no-private.sh

rm -rf dist
mkdir -p "dist/$folder/.claude-plugin"
cp "$manifest" "dist/$folder/.claude-plugin/"
cp README.md LICENSE "dist/$folder/"
cp -R plugins "dist/$folder/plugins"
find "dist/$folder" -name .DS_Store -exec rm -f {} +

# The same check on exactly what goes into the zip, with the same terms file.
terms=${CHECK_NO_PRIVATE_TERMS:-.private-terms.txt}
case $terms in
  none | /*) ;;
  *) terms="$PWD/$terms" ;;
esac
CHECK_NO_PRIVATE_TERMS=$terms scripts/check-no-private.sh "dist/$folder" >/dev/null

if command -v zip >/dev/null 2>&1; then
  (cd dist && zip -qrX "$folder.zip" "$folder")
else
  py=""
  for candidate in python3 python; do
    if "$candidate" -c "import zipfile" >/dev/null 2>&1; then py=$candidate; break; fi
  done
  [ -n "$py" ] || { echo "build-zip: needs zip or Python 3" >&2; exit 1; }
  # Windows keeps no executable bit, so mark files that start with #! as executable in the
  # zip. A hook script unzipped on macOS or Linux then still runs.
  (cd dist && "$py" - "$folder" <<'PY'
import pathlib
import sys
import zipfile

folder = pathlib.Path(sys.argv[1])
with zipfile.ZipFile(f"{folder}.zip", "w", zipfile.ZIP_DEFLATED) as archive:
    for path in sorted(p for p in folder.rglob("*") if p.is_file()):
        info = zipfile.ZipInfo.from_file(path, path.as_posix())
        info.compress_type = zipfile.ZIP_DEFLATED
        info.create_system = 3  # Unix, so the mode below is used when unzipping
        mode = 0o755 if path.read_bytes().startswith(b"#!") else 0o644
        info.external_attr = (0o100000 | mode) << 16
        archive.writestr(info, path.read_bytes())
PY
  )
fi
rm -rf "dist/$folder"
echo "dist/$folder.zip"
