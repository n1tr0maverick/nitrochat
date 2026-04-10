#!/bin/bash
set -e

CUSTOM_DIR="/opt/revolt/custom"

echo "=== NitroChat Setup ==="

# Convert SVGs to PNGs using rsvg-convert
echo "Converting SVGs to PNGs..."
cd "$CUSTOM_DIR/assets"

# Android chrome icons
rsvg-convert -w 192 -h 192 logo.svg -o icons/android-chrome-192x192.png
rsvg-convert -w 512 -h 512 logo.svg -o icons/android-chrome-512x512.png

# Maskable icon
rsvg-convert -w 512 -h 512 masking.svg -o icons/masking-512x512.png

# Favicon sizes
rsvg-convert -w 16 -h 16 logo.svg -o icons/favicon-16x16.png
rsvg-convert -w 32 -h 32 logo.svg -o icons/favicon-32x32.png
rsvg-convert -w 150 -h 150 logo.svg -o icons/mstile-150x150.png

# Apple touch icon
rsvg-convert -w 180 -h 180 logo.svg -o icons/apple-touch.png

# Logo PNGs for assets_default replacements
rsvg-convert -w 256 -h 256 logo.svg -o logo.png
rsvg-convert -w 256 -h 256 logo_round.svg -o logo_round.png

echo "PNG conversion complete."

echo "=== Setup complete! ==="
echo "Now update compose.yml and restart with: cd /opt/revolt && sudo docker compose up -d"
