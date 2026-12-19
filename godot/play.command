#!/bin/bash
# Double-click to play. Needs Godot 4 (brew install --cask godot).
cd "$(dirname "$0")"
exec /Applications/Godot.app/Contents/MacOS/Godot --path .
