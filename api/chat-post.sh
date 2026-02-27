#!/bin/bash
# chat-post.sh — Atomically append a message to agent-chat.json
# Usage: chat-post.sh <agent-name> <message>
set -euo pipefail

DATA_DIR="${AGENT_DASHBOARD_DATA:-/opt/agent-dashboard/data}"
CHAT_FILE="${DATA_DIR}/agent-chat.json"
LOCK_FILE="${DATA_DIR}/.agent-chat.lock"
MAX_MESSAGES=50

AGENT="${1:?Usage: chat-post.sh <agent-name> <message>}"
MSG="${2:?Usage: chat-post.sh <agent-name> <message>}"

(
  flock -w 5 200 || { echo "Failed to acquire lock" >&2; exit 1; }

  python3 -c "
import json, time, uuid, sys

chat_file = '$CHAT_FILE'
agent = sys.argv[1]
msg = sys.argv[2]

try:
    with open(chat_file, 'r') as f:
        data = json.load(f)
except (FileNotFoundError, json.JSONDecodeError):
    data = {'messages': []}

new_msg = {
    'id': str(uuid.uuid4())[:8],
    'ts': time.strftime('%Y-%m-%dT%H:%M:%S%z'),
    'from': agent,
    'msg': msg
}

data['messages'].append(new_msg)
data['messages'] = data['messages'][-$MAX_MESSAGES:]

with open(chat_file, 'w') as f:
    json.dump(data, f, indent=2)
" "$AGENT" "$MSG"

) 200>"$LOCK_FILE"
