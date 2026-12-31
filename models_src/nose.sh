#!/bin/sh
# Changes the reindeer's nose colour and rebuilds everything that shows it. Takes about a minute:
#   sh models_src/nose.sh 4A7FB5
set -e
hex=$(printf '%s' "$1" | tr -d '#')
if ! printf '%s' "$hex" | grep -Eq '^[0-9A-Fa-f]{6}$'; then
	echo "Give a 6-digit hex colour, like this:  sh models_src/nose.sh 4A7FB5"; exit 1
fi
cd "$(dirname "$0")/.."
G=/Applications/Godot.app/Contents/MacOS/Godot
sed -i '' "s/^NOSE_HEX = \"#[0-9A-Fa-f]*\"/NOSE_HEX = \"#$hex\"/" models_src/reindeer_finish.py
echo "1/4 painting him";         python3 models_src/reindeer_finish.py > /dev/null
echo "2/4 loading him into Godot"; "$G" --headless --path game --import > /dev/null 2>&1
echo "3/4 his menu face (a window opens for a moment)"; ONLY=rudolph "$G" --path game -s tools/photo_booth.gd > /dev/null 2>&1
echo "4/4 the web version";      "$G" --headless --path game --export-release Web ../web/index.html > /dev/null 2>&1
echo "Done: his nose is #$hex. Nothing is online until it's committed and pushed."
