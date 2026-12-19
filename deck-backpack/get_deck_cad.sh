#!/usr/bin/env bash
# Downloads Valve's official Steam Deck shell CAD (CC BY-NC-SA 4.0) and puts the
# STL next to sled.scad so the assembly view can show the Deck as a ghost.
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
git clone --depth 1 https://gitlab.steamos.cloud/SteamDeck/hardware.git "$tmp/hardware"
rm -f steamdeck_stl_20220202.stl
cp "$tmp/hardware/steamdeck_stl_20220202.stl" .
cp "$tmp/hardware/steamdeck_2d_20220202.pdf" .
rm -rf "$tmp"
echo "Done: steamdeck_stl_20220202.stl and the keep-out drawing PDF"
