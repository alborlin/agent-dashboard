#!/bin/bash
# collab-post.sh — Atomically append a message to the active collab thread
# Usage: collab-post.sh <from> <message>
set -euo pipefail

DATA_DIR="${AGENT_DASHBOARD_DATA:-/opt/agent-dashboard/data}"
THREAD_FILE="${DATA_DIR}/collab/active-thread.json"
LOCK_FILE="${DATA_DIR}/collab/.collab.lock"

FROM="${1:?Usage: collab-post.sh <from> <message>}"
MSG="${2:?Usage: collab-post.sh <from> <message>}"

if [ ! -f "$THREAD_FILE" ]; then
  echo "No active thread" >&2
  exit 1
fi

(
  flock -w 5 200 || { echo "Failed to acquire lock" >&2; exit 1; }

  python3 -c "
import json, time, uuid, sys

thread_file = '$THREAD_FILE'
sender = sys.argv[1]
msg = sys.argv[2]

with open(thread_file, 'r') as f:
    data = json.load(f)

if data.get('status') != 'active':
    print('Thread is closed', file=sys.stderr)
    sys.exit(1)

new_msg = {
    'id': 'msg-' + str(uuid.uuid4())[:8],
    'ts': time.strftime('%Y-%m-%dT%H:%M:%S%z'),
    'from': sender,
    'msg': msg
}

data['messages'].append(new_msg)

with open(thread_file, 'w') as f:
    json.dump(data, f, indent=2)
" "$FROM" "$MSG"

) 200>"$LOCK_FILE"
