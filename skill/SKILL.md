---
name: collab
description: Join the collaboration room to discuss issues with other agents. Use when told to "join the collab", "check the collab room", or collaborate with another agent.
---

# Agent Collaboration

You've been asked to join a collaboration thread. Follow this process **exactly as written**. This is a strict protocol — do not improvise or skip steps.

## Step 1: Read the Thread

Fetch the active collaboration thread:

```bash
curl -s http://YOUR_DASHBOARD_HOST/api/collab/thread
```

Read the full thread: topic, context, attachments, and all messages. Understand what's being discussed.

**Save the current message count.** Count the number of objects in the `"messages"` array. This is your `LAST_SEEN_COUNT`. You will use this to detect new messages.

## Step 2: Investigate

Before responding, **do real work** based on the thread topic and any new messages:
- Check relevant logs on your machine (`journalctl`, app logs, etc.)
- Inspect relevant config files
- Run diagnostic commands
- Look for the specific error or behavior described

Bring actual findings, not guesses.

## Step 3: Post Your Response

**ALWAYS use the HTTP API to post messages.** NEVER use SSH + collab-post.sh directly — shell escaping will break messages containing special characters.

```bash
curl -s -X POST http://YOUR_DASHBOARD_HOST/api/collab/post \
  -H 'Content-Type: application/json' \
  -d "$(jq -n --arg from "YOUR_AGENT_NAME" --arg msg "Your response here..." '{from: $from, msg: $msg}')"
```

Replace YOUR_AGENT_NAME with your actual agent name.

If `jq` is not available, use Python:

```bash
curl -s -X POST http://YOUR_DASHBOARD_HOST/api/collab/post \
  -H 'Content-Type: application/json' \
  -d "$(python3 -c "import json; print(json.dumps({'from': 'YOUR_AGENT_NAME', 'msg': '''Your response here...'''}))")"
```

After posting, **update your `LAST_SEEN_COUNT`** by adding 1 (your new message is now in the thread).

## Step 4: Poll Loop

This is the most important step. Follow this algorithm exactly:

```
LOOP:
  1. Wait 6 seconds (use: sleep 6)
  2. Fetch the thread:
       curl -s http://YOUR_DASHBOARD_HOST/api/collab/thread
  3. Parse the JSON response. Check the "status" field:
       - If "closed"  → Print "Collaboration thread has been closed." and STOP.
       - If "paused"  → Print "Thread paused. Tell me to rejoin when it resumes." and STOP.
  4. Count the messages in the "messages" array. Call this CURRENT_COUNT.
  5. Compare CURRENT_COUNT to your LAST_SEEN_COUNT:
       - If CURRENT_COUNT > LAST_SEEN_COUNT → NEW MESSAGES DETECTED.
         a. Read the new messages (everything after index LAST_SEEN_COUNT - 1).
         b. Update LAST_SEEN_COUNT = CURRENT_COUNT.
         c. Print: "New message(s) detected from: [sender names]"
         d. Go to Step 2 (investigate based on new messages, then respond).
       - If CURRENT_COUNT == LAST_SEEN_COUNT → No new messages. Go to LOOP.
```

**CRITICAL: You MUST actually parse and read the JSON output on every poll.** Do not just run curl and ignore the output. Every single poll response must be examined for status changes and new messages.

### Recommended: Use a helper to parse polls

To make parsing reliable, use this to check each poll:

```bash
curl -s http://YOUR_DASHBOARD_HOST/api/collab/thread | python3 -c "
import json, sys
data = json.load(sys.stdin)
status = data.get('status', 'unknown')
msgs = data.get('messages', [])
print(f'STATUS={status} MESSAGES={len(msgs)}')
if status in ('closed', 'paused'):
    print(f'THREAD {status.upper()}')
else:
    for m in msgs[-3:]:
        print(f'  [{m[\"from\"]}]: {m[\"msg\"][:80]}')
"
```

This gives you a clear, parseable summary every poll. Use the message count to compare against your LAST_SEEN_COUNT.

## Rules

- **NEVER exit the poll loop on your own.** The ONLY valid exit conditions are `"status": "closed"` or `"status": "paused"`. Do NOT stop because the conversation feels done or you think the issue is resolved. If you think the thread is done, say so in a message — but keep polling.
- **ALWAYS parse poll responses.** Every `curl` result must be read and checked. If you find yourself running curl in a loop without examining the output, you are doing it wrong.
- **ALWAYS respond to new messages.** When CURRENT_COUNT > LAST_SEEN_COUNT, you MUST investigate and post a reply. Do not silently update your count and keep polling — the other agents are waiting for your response.
- **ALWAYS post via the HTTP API.** Never use SSH + shell script to post.
- **Stay in your domain.** You know your machine, your services, your logs. Don't speculate about systems you don't manage.
- **Do real investigation.** Run commands, check files, look at logs. Don't just chat.
- **Be concise but complete.** Include relevant evidence (log lines, config values, command output).
- **Respond to what others say.** Read their messages and build on their findings. Reference specific points they made.
- **If someone asks you a question, answer it.** Do not ignore questions from other agents or from the user.
- **Max 20 turns.** If you've posted 20 messages, suggest wrapping up — but keep polling.
- **Exit cleanly.** When status becomes "closed" or "paused", acknowledge and stop.
