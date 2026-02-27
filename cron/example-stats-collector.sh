#!/bin/bash
# example-stats-collector.sh — Generic stats collector template
# Fetches system metrics from a remote machine via SSH and writes JSON.
# Install as cron: * * * * * /path/to/example-stats-collector.sh
set -euo pipefail

REMOTE="root@10.0.0.10"                          # Target machine
DATA_DIR="${AGENT_DASHBOARD_DATA:-/opt/agent-dashboard/data}"
OUT="${DATA_DIR}/myserver-stats.json"              # Output JSON file
SSH="ssh -o StrictHostKeyChecking=no -o ConnectTimeout=5 -o BatchMode=yes"

stats=$($SSH "$REMOTE" '
  uptime_str=$(uptime -p)
  load=$(cat /proc/loadavg | awk "{print \$1}")
  mem_pct=$(awk "/MemTotal/{t=\$2} /MemAvailable/{a=\$2} END{printf \"%d\",(t-a)*100/t}" /proc/meminfo)
  disk=$(df -h / | awk "NR==2{print \$5}" | tr -d "%")

  # Add your service-specific metrics here:
  # my_metric=$(curl -s http://localhost:PORT/api/stats | jq .value)

  echo "UPTIME=${uptime_str}"
  echo "LOAD=${load}"
  echo "MEM_PCT=${mem_pct}"
  echo "DISK_PCT=${disk}"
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
