#!/bin/sh
set -e
mkdir -p build
godot --headless --path . --export-debug "Android" build/NuclearDroneSim.apk
