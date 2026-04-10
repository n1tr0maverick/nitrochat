# Self-Hosted Discord Alternative on Oracle Always Free VPS

> A complete guide to deploying a production-ready, self-hosted chat platform at zero cost.

---

## Table of Contents

1. [Oracle Always Free Tier — What You Get](#1-oracle-always-free-tier--what-you-get)
2. [Platform Comparison](#2-platform-comparison)
3. [Recommended Stack](#3-recommended-stack)
4. [Infrastructure Requirements](#4-infrastructure-requirements)
5. [Step-by-Step Production Deployment](#5-step-by-step-production-deployment)
6. [Post-Deployment Hardening](#6-post-deployment-hardening)
7. [Backups & Disaster Recovery](#7-backups--disaster-recovery)
8. [Monitoring & Maintenance](#8-monitoring--maintenance)
9. [Scaling & Limits](#9-scaling--limits)

---

## 1. Oracle Always Free Tier — What You Get

### ARM A1 Instance (Primary — use this)

| Resource       | Allocation                                      |
| -------------- | ----------------------------------------------- |
| CPU            | 4 Ampere A1 OCPUs (ARM64, 2.8 GHz)             |
| RAM            | 24 GB                                           |
| Boot Volume    | Up to 200 GB total (across all VMs)             |
| Bandwidth      | 50 Mbps per instance, 10 TB/month outbound      |
| Public IPs     | Up to 6 IPv4 addresses                          |
| Object Storage | 20 GB (Standard + Infrequent Access + Archive)  |

You can run all 4 OCPUs / 24 GB as **one VM** or split across up to 4 VMs.

### AMD x86 Micro Instances (Secondary)

- 2 instances, each with **1 vCPU / 1 GB RAM**
- Good for a lightweight reverse proxy or monitoring node

### Key Advantages

- **Truly always free** — not a trial, no credit card charges
- **10 TB/month egress** — far more generous than AWS/GCP free tiers
- **ARM performance** — consistent, linear scaling; great for containerized workloads

### Gotchas

- ARM (aarch64) — most Docker images support it, but verify before choosing software
- Oracle may reclaim idle instances (keep a lightweight cron or health check running)
- Initial provisioning can fail due to capacity — retry at off-peak hours or use a different region

---

## 2. Platform Comparison

| Platform              | Stack           | Min RAM | Discord UX Match | Voice | Video | Maturity | Docker |
| --------------------- | --------------- | ------- | ----------------- | ----- | ----- | -------- | ------ |
| **Revolt (Stoat)**    | Rust / React    | 2 GB    | 95%               | Yes   | WIP   | Medium   | Yes    |
| **Rocket.Chat**       | Node.js / React | 2 GB    | 60%               | Yes   | Yes   | High     | Yes    |
| **Matrix + Element**  | Python / React  | 1 GB    | 50%               | Yes   | Yes   | High     | Yes    |
| **Spacebar**          | TypeScript      | 2 GB    | 100%*             | Yes   | Yes   | Low-Med  | Yes    |
| **Mattermost**        | Go / React      | 2 GB    | 40%               | Plug  | Plug  | High     | Yes    |
| **Mumble**            | C++             | 256 MB  | 20%               | Yes   | No    | Very High| Yes    |
| **Zulip**             | Python/Django   | 2 GB    | 30%               | Jitsi | Jitsi | High     | Yes    |

*\*Spacebar is Discord API-compatible — you can use the actual Discord client with it.*

### Platform Breakdown

#### Revolt (Stoat) — Best Discord Clone
- Closest UX to Discord (servers, channels, roles, emojis, themes)
- Rust backend = excellent performance per watt on ARM
- Voice works; video is still maturing
- Microservices architecture (multiple containers)
- MongoDB + Redis + RabbitMQ required
- Renamed from Revolt to Stoat in 2025, active development

#### Rocket.Chat — Best All-Rounder
- 10+ years of production use, enterprise-grade
- Text, voice, video, screen sharing, file uploads out of the box
- Jitsi integration for conferencing
- Massive bot/plugin ecosystem
- Native mobile apps (iOS + Android)
- Slack-like more than Discord-like

#### Matrix (Synapse) + Element — Best for Privacy & Federation
- End-to-end encrypted by default
- Federate with other Matrix servers (join rooms on other instances)
- Bridges to Discord, Telegram, Slack, IRC, WhatsApp
- Resource-hungry with large rooms or heavy federation
- Alternative lightweight server: **Conduit** (Rust) or **Dendrite** (Go)

#### Spacebar — Discord API Compatible
- Literally use Discord's official client (or third-party ones like Vesktop)
- Existing Discord bots work with minimal changes
- Younger project, less battle-tested
- SQLite for small deployments, PostgreSQL for production

#### Mumble — Voice-Only Powerhouse
- Sub-20ms latency voice chat
- Runs on 256 MB RAM, handles 100+ users per core
- Perfect companion to a text-only platform
- No video, no rich text, no file sharing

---

## 3. Recommended Stack

### Primary Recommendation: Revolt (Stoat)

**Why**: Closest to Discord UX, Rust backend is efficient on ARM, actively developed, and fits comfortably within Oracle's free resources.

### Alternative: Rocket.Chat

**Why**: If you need mature voice/video now and don't care about matching Discord's UX exactly.

### Resource Budget (Single ARM A1 VM — 4 OCPU / 24 GB)

```
Service                    RAM (est.)    Notes
─────────────────────────────────────────────────────
Caddy (reverse proxy)      ~50 MB        Automatic HTTPS
Revolt/Rocket.Chat         2–4 GB        Main application
MongoDB                    1–2 GB        Primary database
Redis                      ~200 MB       Cache / sessions
RabbitMQ (Revolt only)     ~300 MB       Message queue
MinIO                      ~200 MB       S3-compatible file storage
Coturn                     ~500 MB       TURN/STUN for voice/video
Netdata (monitoring)       ~100 MB       Real-time metrics
─────────────────────────────────────────────────────
Total                      ~5–8 GB       Leaves 16–19 GB headroom
```

---

## 4. Infrastructure Requirements

### Domain & DNS

- **Required**: A domain name (Cloudflare, Namecheap, Porkbun — many offer cheap `.chat`, `.gg` domains)
- **DNS records needed**:
  - `A` record → Oracle VM public IP (e.g., `chat.yourdomain.com`)
  - `A` record → TURN server if separate (e.g., `turn.yourdomain.com`)
  - `MX` / `SPF` / `DKIM` if running your own email

### Reverse Proxy — Caddy (Recommended over Nginx)

- **Automatic HTTPS** via Let's Encrypt — zero SSL configuration
- **HTTP/2 and HTTP/3** by default
- Single binary, ~50 MB RAM
- Config is 5 lines instead of 50

### SSL/TLS — Let's Encrypt (via Caddy)

- Free, automated, 90-day certificates with auto-renewal
- No manual cert management needed if using Caddy
- Requires ports 80 + 443 open

### Database

| Platform    | Database    | Notes                                    |
| ----------- | ----------- | ---------------------------------------- |
| Revolt      | MongoDB 6+  | Required, no alternative                 |
| Rocket.Chat | MongoDB 6+  | Required, no alternative                 |
| Matrix      | PostgreSQL  | Required for production (SQLite for dev) |
| Spacebar    | PostgreSQL  | SQLite for small scale                   |
| Mattermost  | PostgreSQL  | MySQL also supported                     |

### Object Storage — MinIO

- S3-compatible API, self-hosted
- Stores user uploads (images, files, avatars)
- Prevents local disk from filling up
- Alternative: Oracle Object Storage (20 GB free) or Backblaze B2 (10 GB free)

### TURN/STUN — Coturn

- **STUN**: Helps clients discover their public IP (for peer-to-peer connections)
- **TURN**: Relays media when P2P fails (firewalls, symmetric NAT)
- **Required for**: Voice/video in Revolt, Matrix, Rocket.Chat, Spacebar
- **Not needed for**: Mumble (uses its own protocol)
- Ports: UDP 3478, TCP 5349, UDP 49152–65535

### Email — External SMTP (Don't Self-Host)

Self-hosting email is a rabbit hole of spam filters and deliverability issues. Use a free tier:

| Service           | Free Tier              |
| ----------------- | ---------------------- |
| SendGrid          | 100 emails/day         |
| Brevo (Sendinblue)| 300 emails/day         |
| Mailgun           | 5,000 emails/month     |

Configure SPF, DKIM, and DMARC DNS records for deliverability.

---

## 5. Step-by-Step Production Deployment

### Phase 1: Provision the Oracle VM

1. **Sign up** at [cloud.oracle.com](https://cloud.oracle.com) (credit card required for verification, never charged)
2. **Create a Compute Instance**:
   - Shape: `VM.Standard.A1.Flex`
   - OCPUs: 4, Memory: 24 GB
   - Image: **Ubuntu 22.04 Minimal (aarch64)**
   - Boot volume: 100 GB (or up to 200 GB)
   - Add your SSH public key
3. **Configure Networking**:
   - Create a VCN (Virtual Cloud Network) with a public subnet
   - Security List ingress rules — open ports:

     | Port      | Protocol | Purpose              |
     | --------- | -------- | -------------------- |
     | 22        | TCP      | SSH                  |
     | 80        | TCP      | HTTP (Caddy → HTTPS) |
     | 443       | TCP      | HTTPS                |
     | 3478      | UDP      | STUN                 |
     | 5349      | TCP      | TURN/TLS             |
     | 49152–65535 | UDP    | TURN relay range     |

4. **Assign a Reserved Public IP** (so it doesn't change on reboot)

### Phase 2: Base System Setup

SSH into your instance:

```bash
ssh ubuntu@<your-public-ip>
```

Update and install essentials:

```bash
sudo apt update && sudo apt upgrade -y
sudo apt install -y curl wget git ufw fail2ban
```

Configure the OS firewall (iptables — Oracle uses iptables internally, not just security lists):

```bash
sudo iptables -I INPUT 6 -m state --state NEW -p tcp --dport 80 -j ACCEPT
sudo iptables -I INPUT 6 -m state --state NEW -p tcp --dport 443 -j ACCEPT
sudo iptables -I INPUT 6 -m state --state NEW -p udp --dport 3478 -j ACCEPT
sudo iptables -I INPUT 6 -m state --state NEW -p tcp --dport 5349 -j ACCEPT
sudo netfilter-persistent save
```

> **Important**: Oracle's default iptables rules block all traffic except SSH. You *must* add rules at the OS level in addition to the Security List in the web console.

### Phase 3: Install Docker

```bash
# Install Docker
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker $USER

# Install Docker Compose plugin
sudo apt install -y docker-compose-plugin

# Verify
docker --version
docker compose version

# Log out and back in for group changes
exit
```

### Phase 4: Deploy the Chat Platform

#### Option A: Revolt (Stoat)

Create the project directory and configuration:

```bash
mkdir -p ~/revolt && cd ~/revolt
```

Create `docker-compose.yml`:

```yaml
services:
  # MongoDB Database
  database:
    image: mongo:7
    restart: unless-stopped
    volumes:
      - ./data/db:/data/db

  # Redis Cache
  redis:
    image: eqalpha/keydb:latest
    restart: unless-stopped

  # RabbitMQ Message Broker
  rabbitmq:
    image: rabbitmq:3-management
    restart: unless-stopped

  # Revolt API Server
  revolt-api:
    image: ghcr.io/revoltchat/server:latest
    restart: unless-stopped
    depends_on:
      - database
      - redis
      - rabbitmq
    environment:
      REVOLT_MONGODB_URI: mongodb://database:27017/revolt
      REVOLT_REDIS_URI: redis://redis:6379
      REVOLT_RABBIT_URI: amqp://rabbitmq:5672
      REVOLT_PUBLIC_URL: https://chat.yourdomain.com
      REVOLT_EXTERNAL_WS_URL: wss://chat.yourdomain.com/ws
    ports:
      - "127.0.0.1:14701:14701"  # API
      - "127.0.0.1:14702:14702"  # WebSocket

  # Revolt Web Client
  revolt-web:
    image: ghcr.io/revoltchat/client:latest
    restart: unless-stopped
    ports:
      - "127.0.0.1:5000:5000"
```

> **Note**: Revolt's deployment is evolving. Check [github.com/revoltchat/self-hosted](https://github.com/revoltchat/self-hosted) for the latest `docker-compose.yml` and `Revolt.toml` configuration file format before deploying.

#### Option B: Rocket.Chat

```bash
mkdir -p ~/rocketchat && cd ~/rocketchat
```

Create `docker-compose.yml`:

```yaml
services:
  rocketchat:
    image: registry.rocket.chat/rocketchat/rocket.chat:latest
    restart: unless-stopped
    environment:
      MONGO_URL: mongodb://mongodb:27017/rocketchat?replicaSet=rs0
      MONGO_OPLOG_URL: mongodb://mongodb:27017/local?replicaSet=rs0
      ROOT_URL: https://chat.yourdomain.com
      PORT: "3000"
      DEPLOY_METHOD: docker
      DEPLOY_PLATFORM: ""
      MAIL_URL: smtps://apikey:YOUR_SENDGRID_KEY@smtp.sendgrid.net:465
    depends_on:
      - mongodb
    ports:
      - "127.0.0.1:3000:3000"
    volumes:
      - ./uploads:/app/uploads

  mongodb:
    image: docker.io/bitnami/mongodb:7.0
    restart: unless-stopped
    volumes:
      - ./data/db:/bitnami/mongodb
    environment:
      MONGODB_REPLICA_SET_MODE: primary
      MONGODB_REPLICA_SET_NAME: rs0
      MONGODB_PORT_NUMBER: "27017"
      MONGODB_INITIAL_PRIMARY_HOST: mongodb
      MONGODB_INITIAL_PRIMARY_PORT_NUMBER: "27017"
      MONGODB_ADVERTISED_HOSTNAME: mongodb
      ALLOW_EMPTY_PASSWORD: "yes"
```

Start it:

```bash
docker compose up -d
```

### Phase 5: Set Up Caddy (Reverse Proxy + Auto-HTTPS)

```bash
mkdir -p ~/caddy && cd ~/caddy
```

Create `docker-compose.yml`:

```yaml
services:
  caddy:
    image: caddy:2-alpine
    restart: unless-stopped
    network_mode: host
    volumes:
      - ./Caddyfile:/etc/caddy/Caddyfile
      - ./data:/data
      - ./config:/config
```

Create `Caddyfile`:

For **Revolt**:
```
chat.yourdomain.com {
    # Web client
    handle / {
        reverse_proxy 127.0.0.1:5000
    }

    # API
    handle /api/* {
        reverse_proxy 127.0.0.1:14701
    }

    # WebSocket
    handle /ws {
        reverse_proxy 127.0.0.1:14702
    }
}
```

For **Rocket.Chat**:
```
chat.yourdomain.com {
    reverse_proxy 127.0.0.1:3000 {
        header_up X-Forwarded-Proto {scheme}
        header_up X-Forwarded-For {remote_host}
    }
}
```

Start Caddy:

```bash
docker compose up -d
```

Caddy will automatically obtain and renew Let's Encrypt certificates.

### Phase 6: Set Up Coturn (Voice/Video)

```bash
mkdir -p ~/coturn && cd ~/coturn
```

Create `turnserver.conf`:

```ini
# Network
listening-port=3478
tls-listening-port=5349
listening-ip=0.0.0.0
external-ip=YOUR_PUBLIC_IP
relay-ip=YOUR_PRIVATE_IP
min-port=49152
max-port=65535

# Authentication
use-auth-secret
static-auth-secret=GENERATE_A_LONG_RANDOM_SECRET_HERE
realm=turn.yourdomain.com

# TLS (use Caddy's certificates or generate separately)
# cert=/etc/ssl/certs/turn.pem
# pkey=/etc/ssl/private/turn.key

# Logging
log-file=/var/log/turnserver.log
verbose

# Security
no-multicast-peers
denied-peer-ip=10.0.0.0-10.255.255.255
denied-peer-ip=172.16.0.0-172.31.255.255
denied-peer-ip=192.168.0.0-192.168.255.255

# Performance
total-quota=100
stale-nonce=600
```

Create `docker-compose.yml`:

```yaml
services:
  coturn:
    image: coturn/coturn:latest
    restart: unless-stopped
    network_mode: host
    volumes:
      - ./turnserver.conf:/etc/turnserver.conf:ro
```

```bash
docker compose up -d
```

### Phase 7: Set Up MinIO (File Storage)

```bash
mkdir -p ~/minio && cd ~/minio
```

Create `docker-compose.yml`:

```yaml
services:
  minio:
    image: quay.io/minio/minio:latest
    restart: unless-stopped
    command: server /data --console-address ":9001"
    environment:
      MINIO_ROOT_USER: minioadmin
      MINIO_ROOT_PASSWORD: CHANGE_THIS_TO_A_STRONG_PASSWORD
    volumes:
      - ./data:/data
    ports:
      - "127.0.0.1:9000:9000"
      - "127.0.0.1:9001:9001"
```

Add to your Caddyfile:

```
s3.yourdomain.com {
    reverse_proxy 127.0.0.1:9000
}
```

```bash
docker compose up -d
```

Create a bucket for uploads via the MinIO console at `https://s3.yourdomain.com:9001` or via CLI:

```bash
docker exec -it minio-minio-1 mc alias set local http://localhost:9000 minioadmin YOUR_PASSWORD
docker exec -it minio-minio-1 mc mb local/uploads
docker exec -it minio-minio-1 mc anonymous set download local/uploads
```

---

## 6. Post-Deployment Hardening

### SSH Hardening

```bash
sudo nano /etc/ssh/sshd_config
```

Set:
```
PermitRootLogin no
PasswordAuthentication no
PubkeyAuthentication yes
MaxAuthTries 3
```

```bash
sudo systemctl restart sshd
```

### Fail2Ban

```bash
sudo apt install -y fail2ban
sudo systemctl enable fail2ban
sudo systemctl start fail2ban
```

### Automatic Security Updates

```bash
sudo apt install -y unattended-upgrades
sudo dpkg-reconfigure --priority=low unattended-upgrades
```

### Docker Security

- Run containers as non-root where possible
- Use `read_only: true` for containers that don't need write access
- Set memory limits per container:

```yaml
services:
  revolt-api:
    # ...
    deploy:
      resources:
        limits:
          memory: 4G
```

### Keep Oracle From Reclaiming Your Instance

Oracle may reclaim idle Always Free instances. Prevent this:

```bash
# Add a lightweight cron job that generates minimal but real CPU activity
(crontab -l 2>/dev/null; echo "*/5 * * * * /usr/bin/uptime >> /dev/null 2>&1") | crontab -
```

Your chat server traffic should already prevent reclamation, but this is insurance.

---

## 7. Backups & Disaster Recovery

### What to Back Up

| Data                 | Method               | Frequency |
| -------------------- | -------------------- | --------- |
| MongoDB              | `mongodump`          | Daily     |
| User uploads (MinIO) | `mc mirror` / rsync  | Daily     |
| Config files         | git or tarball       | On change |
| Docker Compose files | git repo             | On change |

### Automated Backup Script

Create `~/backup.sh`:

```bash
#!/bin/bash
set -euo pipefail

BACKUP_DIR="/home/ubuntu/backups"
DATE=$(date +%Y-%m-%d_%H-%M)
mkdir -p "$BACKUP_DIR"

# MongoDB dump
docker exec mongodb mongodump --archive="/tmp/mongo-$DATE.gz" --gzip
docker cp mongodb:/tmp/mongo-$DATE.gz "$BACKUP_DIR/"

# MinIO data (mirror to local backup dir)
docker exec minio-minio-1 mc mirror local/uploads /tmp/uploads-backup/ 2>/dev/null || true
# Or simply back up the MinIO data volume
tar -czf "$BACKUP_DIR/minio-$DATE.tar.gz" ~/minio/data/

# Config files
tar -czf "$BACKUP_DIR/config-$DATE.tar.gz" \
  ~/revolt/docker-compose.yml \
  ~/caddy/Caddyfile \
  ~/coturn/turnserver.conf \
  ~/minio/docker-compose.yml

# Retain last 7 days
find "$BACKUP_DIR" -type f -mtime +7 -delete

echo "Backup completed: $DATE"
```

```bash
chmod +x ~/backup.sh
```

Schedule via cron (daily at 3 AM):

```bash
(crontab -l 2>/dev/null; echo "0 3 * * * /home/ubuntu/backup.sh >> /home/ubuntu/backups/backup.log 2>&1") | crontab -
```

### Off-Site Backup

Push backups to Oracle Object Storage (20 GB free) or Backblaze B2 (10 GB free) using `rclone`:

```bash
sudo apt install -y rclone
rclone config  # Set up remote (Oracle OCI or Backblaze B2)
rclone sync ~/backups remote:chat-backups --max-age 7d
```

---

## 8. Monitoring & Maintenance

### Netdata (Real-Time Monitoring)

```bash
docker run -d \
  --name=netdata \
  --pid=host \
  --network=host \
  -v netdataconfig:/etc/netdata \
  -v netdatalib:/var/lib/netdata \
  -v netdatacache:/var/cache/netdata \
  -v /:/host/root:ro,rslave \
  -v /etc/passwd:/host/etc/passwd:ro \
  -v /etc/group:/host/etc/group:ro \
  -v /etc/localtime:/host/etc/localtime:ro \
  -v /proc:/host/proc:ro \
  -v /sys:/host/sys:ro \
  -v /var/log:/host/var/log:ro \
  -v /var/run/docker.sock:/var/run/docker.sock:ro \
  --restart unless-stopped \
  --cap-add SYS_PTRACE \
  --security-opt apparmor=unconfined \
  netdata/netdata
```

Add to Caddyfile (password-protect it):

```
monitor.yourdomain.com {
    basicauth * {
        admin $2a$14$USE_CADDY_HASH_COMMAND_TO_GENERATE
    }
    reverse_proxy 127.0.0.1:19999
}
```

Generate the password hash: `docker run --rm caddy:2-alpine caddy hash-password --plaintext 'your-password'`

### External Uptime Monitoring

- [UptimeRobot](https://uptimerobot.com) — free, 50 monitors, 5-min intervals
- [Healthchecks.io](https://healthchecks.io) — free, cron job monitoring
- Set up alerts for HTTPS endpoint, WebSocket endpoint, and TURN port

### Docker Container Health

Check status:

```bash
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
```

Watch logs:

```bash
docker compose -f ~/revolt/docker-compose.yml logs -f --tail=50
```

### Update Procedure

```bash
cd ~/revolt  # or ~/rocketchat
docker compose pull
docker compose up -d
docker image prune -f
```

Schedule monthly updates. Always back up before updating.

---

## 9. Scaling & Limits

### What 4 OCPU / 24 GB Can Handle

| Metric                     | Estimate         |
| -------------------------- | ---------------- |
| Concurrent text users      | 200–500          |
| Concurrent voice users     | 30–50            |
| Stored messages             | Millions         |
| File storage (100 GB disk) | ~50 GB usable    |
| Monthly bandwidth           | 10 TB (generous) |

### When You'll Hit Limits

- **Storage** is the first bottleneck — user uploads fill disk fast. Use MinIO with cleanup policies or external S3.
- **Voice/video** is CPU-intensive — 50+ concurrent voice users will strain 4 OCPUs.
- **MongoDB** will want more RAM as data grows — monitor with `db.stats()`.

### Scaling Options

1. **Split services** across multiple ARM VMs (e.g., database on one, app on another)
2. **Use AMD micro instances** for Caddy + monitoring (offload from main VM)
3. **External database** — Oracle Autonomous Database has an Always Free tier (20 GB)
4. **External storage** — Backblaze B2 / Cloudflare R2 for unlimited file uploads
5. **Cloudflare Tunnel** — hide your server IP, get DDoS protection (free tier)

### Cloudflare Tunnel (Recommended Addition)

Instead of exposing your VM directly, use Cloudflare Tunnel:

```bash
# Install cloudflared
curl -L https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-arm64 -o /usr/local/bin/cloudflared
chmod +x /usr/local/bin/cloudflared

# Authenticate and create tunnel
cloudflared tunnel login
cloudflared tunnel create chat-tunnel
cloudflared tunnel route dns chat-tunnel chat.yourdomain.com
```

Benefits: DDoS protection, hides origin IP, no need to open ports 80/443.

---

## Quick Reference: Full Architecture Diagram

```
Internet
  │
  ├── Cloudflare (optional CDN/DDoS protection)
  │
  └── Oracle ARM A1 (4 OCPU / 24 GB RAM / 100 GB disk)
       │
       ├── Caddy (:80/:443)
       │    ├── chat.yourdomain.com  → Revolt/Rocket.Chat
       │    ├── s3.yourdomain.com    → MinIO
       │    └── monitor.yourdomain.com → Netdata
       │
       ├── Revolt API + Web Client
       │    ├── MongoDB (data store)
       │    ├── Redis (cache)
       │    └── RabbitMQ (message queue)
       │
       ├── MinIO (S3-compatible file storage)
       │
       ├── Coturn (:3478 UDP, :5349 TCP)
       │    └── TURN/STUN for voice/video
       │
       └── Netdata (monitoring dashboard)
```

---

## TL;DR — Fastest Path to Production

1. Sign up for Oracle Cloud, provision a **4 OCPU / 24 GB ARM** instance with Ubuntu 22.04
2. Open ports 22, 80, 443, 3478, 5349 in both Security List **and** iptables
3. Install Docker
4. Deploy **Revolt** (Discord-like) or **Rocket.Chat** (full-featured) via Docker Compose
5. Deploy **Caddy** for automatic HTTPS
6. Deploy **Coturn** for voice/video relay
7. Deploy **MinIO** for file uploads
8. Configure an external SMTP provider (SendGrid free tier)
9. Set up automated backups + monitoring
10. Point your domain's DNS to the VM and you're live

**Total cost: $0/month. Total setup time: 2–4 hours.**
