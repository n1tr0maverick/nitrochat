FROM ghcr.io/revoltchat/client:master

# Override index.html in the source dist (before inject copies it)
COPY index.html /usr/src/app/dist/index.html

# Override manifest
COPY manifest.webmanifest /usr/src/app/dist/manifest.webmanifest

# Add custom CSS directory
COPY nitrochat.css /usr/src/app/dist/custom/nitrochat.css

# Override icon assets
COPY assets/icons/ /usr/src/app/dist/assets_default/icons/
COPY assets/logo.svg /usr/src/app/dist/assets_default/wide.svg
COPY assets/logo.png /usr/src/app/dist/assets_default/logo.png
COPY assets/logo_round.png /usr/src/app/dist/assets_default/logo_round.png

# Replace user-visible "Revolt" branding with "NitroChat" in ALL JS files
# Step 1: Protect internal code refs by using a placeholder
# Step 2: Blanket replace "Revolt" -> "NitroChat"
# Step 3: Restore protected refs
RUN find /usr/src/app/dist/assets -name '*.js' -exec \
    sed -i \
      -e 's/RevoltApp/__RVAPP__/g' \
      -e 's/Revolt/NitroChat/g' \
      -e 's/__RVAPP__/RevoltApp/g' \
    {} +

# Also replace in the CSS file that references RevoltApp
# (the CSS filename is referenced by hash, so it's fine)
RUN find /usr/src/app/dist/assets -name 'RevoltApp*.css' -exec \
    sed -i 's/Revolt/NitroChat/g' {} + 2>/dev/null; true
