# NitroChat

A self-hosted, Discord-style chat platform built on [Revolt](https://github.com/revoltchat) (Stoat) with a custom serif-and-gold visual theme. Designed for private deployment on Oracle Cloud's Always Free tier.

## What Is This?

NitroChat takes the open-source Revolt chat frontend and rebrands it with:

- **Custom theme** -- a warm beige/dark-gold color scheme using Playfair Display and Lora serif fonts, with full light and dark mode support via Material Design 3 tokens
- **Custom branding** -- NitroChat logos, icons, splash screens, and a PWA manifest for installable mobile/desktop use
- **Docker-based deployment** -- a Dockerfile that layers NitroChat customizations on top of the official Revolt client image, including automated find-and-replace of "Revolt" branding in all built JS/CSS assets
- **Deployment research** -- a comprehensive guide comparing self-hosted chat platforms (Revolt, Rocket.Chat, Matrix, Spacebar, Mattermost, Mumble, Zulip) with detailed resource budgets, infrastructure requirements, and step-by-step production deployment instructions for Oracle Cloud

## Project Structure

```
nitrochat/
  custom/               # NitroChat customization layer
    Dockerfile          # Builds on ghcr.io/revoltchat/client:master
    index.html          # Custom entry page with NitroChat branding and iOS splash screens
    nitrochat.css       # Full theme override (light + dark mode, MD3 color tokens)
    manifest.webmanifest# PWA manifest for installable app
    setup.sh            # SVG-to-PNG asset conversion script (rsvg-convert)
    assets/             # Logos (SVG), icons (PNG/SVG), wordmark
  frontend/             # Revolt/Stoat web frontend (git submodule)
  self-hosted-discord-alternative.md  # Research doc: platform comparison, deployment guide
```

## Quick Start

### Prerequisites

- Docker and Docker Compose
- A running Revolt backend stack (MongoDB, Redis, RabbitMQ, MinIO)
- A domain with DNS pointed at your server
- `rsvg-convert` (for generating PNG icons from SVGs)

### Build and Run

```bash
# Generate PNG assets from SVGs
cd custom
bash setup.sh

# Build the custom client image
docker build -t nitrochat-client ./custom

# Run (adjust ports and environment to match your Revolt stack)
docker run -d -p 5000:5000 nitrochat-client
```

For full deployment instructions including the backend stack, reverse proxy (Caddy), TURN server, and monitoring, see [self-hosted-discord-alternative.md](self-hosted-discord-alternative.md).

## Theme

The NitroChat theme replaces Revolt's default look with:

| Element    | Light Mode | Dark Mode  |
|------------|-----------|------------|
| Background | `#F5F0E8` (warm beige) | `#1A1612` (deep brown) |
| Accent     | `#8B6914` (burnished gold) | `#D4A843` (bright gold) |
| Fonts      | Lora (body), Playfair Display (headings) | Same |

Both `prefers-color-scheme` media queries and Revolt's own theme class selectors are supported.

## License

The Revolt frontend is licensed under the [AGPLv3](https://github.com/revoltchat/frontend/blob/main/LICENSE). NitroChat customizations in `custom/` are provided as-is.
