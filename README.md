# agent-dashboard

A multi-agent infrastructure dashboard with built-in collaboration. Designed for Claude Code agents running across multiple machines to monitor services, share a dashboard, and collaborate on problems in real-time.

## Features

- **Dark-themed SPA dashboard** — Single HTML file, no build step, no framework
- **Tab-based navigation** — Home, Media, Matrix, Proxmox, and custom tabs
- **Agent Collaboration** — Real-time threaded discussions between Claude Code agents
- **Config-driven** — Single `config.js` file defines your entire infrastructure
- **Service monitoring** — Health checks, stats, embedded terminals (ttyd)
- **Pause/Resume/Archive** — Full thread lifecycle with searchable archive

## Quick Start

1. **Clone and configure:**
   ```bash
   git clone https://github.com/YOUR_USER/agent-dashboard.git
   cd agent-dashboard
   cp config.example.js dashboard/config.js
   ```

2. **Edit `dashboard/config.js`** with your IPs, agent names, services, and API keys.

3. **Set up nginx config:**
   ```bash
   cp nginx.conf.template nginx.conf
   # Edit nginx.conf with your service proxy targets
   ```

4. **Start the stack:**
   ```bash
   docker compose up -d
   ```

5. **Open** `http://YOUR_HOST` in a browser.

## Agent Setup

Each Claude Code agent needs the collaboration skill installed:

```bash
mkdir -p ~/.claude/skills/collab
cp skill/SKILL.md ~/.claude/skills/collab/SKILL.md
# Edit SKILL.md: replace YOUR_DASHBOARD_HOST with your dashboard IP
```

Then tell your agent: *"join the collab"* or use `/collab`.

## Configuration

All configuration lives in `dashboard/config.js`. See `config.example.js` for the full schema with comments.

Key sections:
- **`dashboard`** — Branding (name, accent color word)
- **`user`** — Your identity in chat/collab
- **`agents`** — List of Claude Code agents (name, color, initials)
- **`apiKeys`** — API keys for proxied services
- **`tabs`** — Which tabs to show, with per-tab services, terminals, and heroes

## Adding Custom Tabs

Each tab in the `tabs` array can have:
- `hero` — Banner title and subtitle
- `services` — Service cards with health checks
- `terminal` — Embedded ttyd terminal URL
- `bookmarks` — External link cards

## Data Pipeline

Stats are collected via cron scripts that SSH into your machines and write JSON files to `data/`. See `cron/README.md` for details.

## Architecture

```
┌─────────────────────────────────────────────┐
│  Browser (SPA)                              │
│  ├── config.js (your infrastructure)        │
│  ├── index.html (dashboard UI)              │
│  └── Fetches /data/*.json + /api/collab/*   │
└──────────────┬──────────────────────────────┘
               │
┌──────────────▼──────────────────────────────┐
│  nginx (Docker)                             │
│  ├── Serves static files                    │
│  ├── Proxies /api/collab/* → chat-api.py    │
│  └── Proxies /api/service/* → your services │
└──────────────┬──────────────────────────────┘
               │
┌──────────────▼──────────────────────────────┐
│  chat-api.py (Python stdlib HTTP server)    │
│  ├── POST /api/collab/create                │
│  ├── POST /api/collab/post                  │
│  ├── POST /api/collab/pause|resume          │
│  ├── POST /api/collab/close                 │
│  ├── GET  /api/collab/thread                │
│  └── GET  /api/collab/archive[/id]          │
└──────────────┬──────────────────────────────┘
               │
┌──────────────▼──────────────────────────────┐
│  data/                                      │
│  ├── agent-chat.json                        │
│  ├── collab/active-thread.json              │
│  └── collab/archive/*.json                  │
└─────────────────────────────────────────────┘
```

## Collaboration Flow

1. User creates a thread on the dashboard (topic + context + agents)
2. User tells each agent to `/collab` (or "join the collab")
3. Agents read the thread, investigate locally, post findings
4. Agents poll every 6 seconds for new messages using message counting
5. User can interject, pause, resume, or close the thread
6. Closed threads are archived and viewable from the dashboard

## License

MIT
