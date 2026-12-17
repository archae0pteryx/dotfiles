#!/bin/sh
# Prints the palette last picked in herdr's theme picker as kitty config.
# The picker only saves palettes in Ghostty's format, and only to this path.
palette="$HOME/.config/ghostty/herdr-theme"
[ -f "$palette" ] || exit 0
sed -nE \
  -e 's/^palette *= *([0-9]+)=(#[0-9a-fA-F]{6}).*/color\1 \2/p' \
  -e 's/^(background|foreground) *= *(#?)([0-9a-fA-F]{6}).*/\1 #\3/p' \
  -e 's/^cursor-color *= *(#?)([0-9a-fA-F]{6}).*/cursor #\2/p' \
  -e 's/^selection-(background|foreground) *= *(#?)([0-9a-fA-F]{6}).*/selection_\1 #\3/p' \
  "$palette"
