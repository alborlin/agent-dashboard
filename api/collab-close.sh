#!/bin/bash
# collab-close.sh — Close the active thread and archive it
set -euo pipefail

DATA_DIR="${AGENT_DASHBOARD_DATA:-/opt/agent-dashboard/data}"
THREAD_FILE="${DATA_DIR}/collab/active-thread.json"
ARCHIVE_DIR="${DATA_DIR}/collab/archive"
LOCK_FILE="${DATA_DIR}/collab/.collab.lock"

if [ ! -f "$THREAD_FILE" ]; then
  echo "No active thread" >&2
  exit 1
fi

(
  flock -w 5 200 || { echo "Failed to acquire lock" >&2; exit 1; }

  python3 -c "
import json, time, sys, shutil

thread_file = '$THREAD_FILE'
archive_dir = '$ARCHIVE_DIR'

with open(thread_file, 'r') as f:
    data = json.load(f)

data['status'] = 'closed'
data['closed'] = time.strftime('%Y-%m-%dT%H:%M:%S%z')

with open(thread_file, 'w') as f:
    json.dump(data, f, indent=2)

# Archive
archive_name = data['id'] + '-' + time.strftime('%Y%m%d-%H%M%S') + '.json'
archive_path = archive_dir + '/' + archive_name
shutil.copy2(thread_file, archive_path)

print(json.dumps({'ok': True, 'archived': archive_name}))
"

) 200>"$LOCK_FILE"
