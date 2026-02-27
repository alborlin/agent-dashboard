#!/bin/bash
# collab-create.sh — Create a new collaboration thread
# Usage: collab-create.sh <topic> <agents-csv> <context> [attachments-json] [initiator]
set -euo pipefail

DATA_DIR="${AGENT_DASHBOARD_DATA:-/opt/agent-dashboard/data}"
THREAD_FILE="${DATA_DIR}/collab/active-thread.json"
LOCK_FILE="${DATA_DIR}/collab/.collab.lock"

TOPIC="${1:?Usage: collab-create.sh <topic> <agents-csv> <context> [attachments-json] [initiator]}"
AGENTS_CSV="${2:?Usage: collab-create.sh <topic> <agents-csv> <context>}"
CONTEXT="${3:?Usage: collab-create.sh <topic> <agents-csv> <context>}"
ATTACHMENTS="${4:-[]}"
INITIATOR="${5:-admin}"

(
  flock -w 5 200 || { echo "Failed to acquire lock" >&2; exit 1; }

  python3 -c "
import json, time, uuid, sys

thread_file = '$THREAD_FILE'
topic = sys.argv[1]
agents_csv = sys.argv[2]
context = sys.argv[3]
attachments_raw = sys.argv[4]
initiator = sys.argv[5]

agents = [a.strip() for a in agents_csv.split(',') if a.strip()]

try:
    attachments = json.loads(attachments_raw)
except:
    attachments = []

thread_id = str(uuid.uuid4())[:8]

data = {
    'id': thread_id,
    'status': 'active',
    'created': time.strftime('%Y-%m-%dT%H:%M:%S%z'),
    'topic': topic,
    'agents': agents,
    'context': context,
    'attachments': attachments,
    'messages': [
        {
            'id': 'msg-' + str(uuid.uuid4())[:8],
            'ts': time.strftime('%Y-%m-%dT%H:%M:%S%z'),
            'from': initiator,
            'msg': topic + (('\n\nContext:\n' + context) if context else '')
        }
    ]
}

with open(thread_file, 'w') as f:
    json.dump(data, f, indent=2)

print(json.dumps({'ok': True, 'id': thread_id}))
" "$TOPIC" "$AGENTS_CSV" "$CONTEXT" "$ATTACHMENTS" "$INITIATOR"

) 200>"$LOCK_FILE"
