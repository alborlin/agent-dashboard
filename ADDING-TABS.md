# Adding Custom Tabs

This dashboard ships with **Home** and **Collab** tabs. You can add your own tabs to monitor any service, server, or application.

## Overview

Adding a tab requires 3 things:

1. **A data source** — A cron script that collects stats and writes a JSON file
2. **HTML + JS in index.html** — The tab's layout and rendering logic
3. **A config entry** — An entry in `config.js` for the tab's metadata

```
Your Machine (cron) ──SSH──> Dashboard Host ──> data/your-stats.json
                                                      │
                                 nginx serves it ◄────┘
                                      │
                                 Dashboard JS fetches & renders
```

## Step 1: Create a Stats Collector

Create a script that gathers metrics and writes JSON. See `cron/example-stats-collector.sh` for a template.

```bash
#!/bin/bash
set -euo pipefail
REMOTE="root@10.0.0.10"
DATA_DIR="${AGENT_DASHBOARD_DATA:-/opt/agent-dashboard/data}"
OUT="${DATA_DIR}/myserver-stats.json"
SSH="ssh -o StrictHostKeyChecking=no -o ConnectTimeout=5 -o BatchMode=yes"

stats=$($SSH "$REMOTE" '
  echo "UPTIME=$(uptime -p)"
  echo "LOAD=$(cat /proc/loadavg | awk "{print \$1}")"
  echo "MEM_PCT=$(awk "/MemTotal/{t=\$2} /MemAvailable/{a=\$2} END{printf \"%d\",(t-a)*100/t}" /proc/meminfo)"
  echo "DISK_PCT=$(df -h / | awk "NR==2{print \$5}" | tr -d "%")"
' 2>/dev/null) || { echo '{"error":"ssh_failed"}' > "$OUT"; exit 1; }

get_val() { echo "$stats" | grep "^$1=" | head -1 | cut -d= -f2-; }

cat > "$OUT" <<EOF
{
  "updated": "$(date -Iseconds)",
  "uptime": "$(get_val UPTIME)",
  "load": "$(get_val LOAD)",
  "mem_pct": $(get_val MEM_PCT),
  "disk_pct": $(get_val DISK_PCT)
}
EOF
```

Install as a cron job:
```bash
chmod +x cron/update-myserver-stats.sh
crontab -e
# Add: * * * * * /path/to/update-myserver-stats.sh
```

## Step 2: Add the Tab Config

Add an entry to the `tabs` array in `dashboard/config.js`:

```javascript
{
  id: 'myserver',           // Unique ID (used in HTML: tab-myserver)
  label: 'My Server',       // Tab button label
  hero: {
    accent: 'MY',            // Gold-highlighted word
    title: 'SERVER',          // Rest of the title
    subtitle: 'Ubuntu 24.04 — 8 Cores — 32 GB RAM',
  },
  terminal: { url: 'http://10.0.0.10:7681' },  // Optional ttyd URL
},
```

## Step 3: Add Tab HTML

In `dashboard/index.html`, find the comment `<!-- ═══════════ COLLAB TAB ═══════════ -->` and add your tab **before** it:

```html
<!-- ═══════════ MYSERVER TAB ═══════════ -->
<div class="tab-content" id="tab-myserver">

  <!-- Hero banner (populated from config by initFromConfig) -->
  <div class="home-hero fade-in">
    <div class="home-hero-title" id="myserverHeroTitle"></div>
    <div class="home-hero-sub" id="myserverHeroSub"></div>
  </div>

  <!-- Host Health -->
  <div class="section-title"><span class="dot"></span> Host Health</div>
  <div class="panel" style="margin-bottom:24px;">
    <div style="display:grid;grid-template-columns:repeat(auto-fill,minmax(140px,1fr));gap:16px;">
      <div style="text-align:center;">
        <div class="home-summary-value" id="msUptime">--</div>
        <div class="home-summary-label">Uptime</div>
      </div>
      <div style="text-align:center;">
        <div class="home-summary-value" id="msLoad">--</div>
        <div class="home-summary-label">Load Avg</div>
      </div>
      <div style="text-align:center;">
        <div class="home-summary-value" id="msMem">--</div>
        <div class="home-summary-label">Memory</div>
      </div>
      <div style="text-align:center;">
        <div class="home-summary-value" id="msDisk">--</div>
        <div class="home-summary-label">Disk</div>
      </div>
    </div>
  </div>

  <!-- Add more sections as needed using class="section-title" and class="panel" -->

</div><!-- /tab-myserver -->
```

## Step 4: Add Tab JS

In the `<script>` section of `index.html`, add your fetch function before the `// ── COLLAB TAB` comment:

```javascript
// ── MYSERVER TAB ──────────────────────────────────────
async function fetchMyServerStats() {
  try {
    const d = await safeFetch('/data/myserver-stats.json');
    setVal('msUptime', d.uptime);
    setVal('msLoad', d.load);
    setVal('msMem', d.mem_pct + '%');
    setVal('msDisk', d.disk_pct + '%');
  } catch {
    // Stats not available
  }
}
```

## Step 5: Wire Up Init and Refresh

In the initialization section (find `setupCollabUI();`), add before it:

```javascript
// My Server
fetchMyServerStats();
```

In the intervals section (find the `setInterval` block), add:

```javascript
setInterval(fetchMyServerStats, 60000);   // refresh every 60s
```

## Step 6: Register the Hero Banner

In the `initFromConfig()` function, find the `setHero` calls and add:

```javascript
setHero('myserver', 'myserver');
```

## Step 7: Add Terminal (Optional)

If your server runs [ttyd](https://github.com/tsl0922/ttyd), add a terminal section to your tab HTML:

```html
<div class="section-title terminal-toggle" id="msTerminalToggle"
     style="cursor:pointer;user-select:none;">
  <span class="dot"></span> Terminal
  <span id="msTerminalArrow" style="float:right;font-size:0.7em;opacity:0.5;transition:transform 0.3s;">&#9660;</span>
</div>
<div id="msTerminalPanel" style="display:none;margin-bottom:1.5rem;">
  <div style="border:1px solid var(--border);border-radius:12px;overflow:hidden;background:#000;">
    <iframe id="msTerminalFrame" style="width:100%;height:420px;border:none;display:block;" loading="lazy"></iframe>
  </div>
</div>
```

And add the JS toggle function:

```javascript
function setupMsTerminalToggle() {
  const myTab = CFG.tabs.find(t => t.id === 'myserver');
  const toggle = document.getElementById('msTerminalToggle');
  const panel = document.getElementById('msTerminalPanel');
  const arrow = document.getElementById('msTerminalArrow');
  const frame = document.getElementById('msTerminalFrame');
  if (!toggle || !panel) return;
  toggle.addEventListener('click', () => {
    const open = panel.style.display === 'none';
    panel.style.display = open ? 'block' : 'none';
    arrow.style.transform = open ? 'rotate(180deg)' : '';
    if (open && !frame.src && myTab && myTab.terminal) frame.src = myTab.terminal.url;
  });
}
```

Call `setupMsTerminalToggle();` in the init section.

## Design Reference

| CSS Class | Purpose |
|-----------|---------|
| `.panel` | Glass-card container (background, border, blur) |
| `.section-title` | Section header (uppercase, with `.dot` indicator) |
| `.fade-in` | Entry animation |
| `.home-summary-value` | Big stat number (Outfit 700, amber) |
| `.home-summary-label` | Small label below stat |
| `.svc-card` | Service link card with hover glow |
| `.svc-dot` | Health indicator (add `.online` or `.offline`) |

| CSS Variable | Value | Purpose |
|-------------|-------|---------|
| `--amber` | `#e8a845` | Primary accent (gold) |
| `--green` | `#4ade80` | Success / online |
| `--red` | `#f87171` | Error / offline |
| `--text` | `#e2dfd9` | Primary text |
| `--text-dim` | `#5e5a54` | Muted text |
| `--surface` | `rgba(255,255,255,0.03)` | Card background |

| JS Helper | Usage |
|-----------|-------|
| `safeFetch(url)` | Fetch with 8s timeout, returns parsed JSON |
| `escHtml(str)` | HTML entity escape |
| `setVal(id, val)` | Set element textContent by ID |
| `formatNum(n)` | Format `1234` → `"1.2K"` |
