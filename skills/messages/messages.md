---
name: messages
description: >
  Send an iMessage or email to a contact. Use when Simon says "send [person] a message",
  "text [person]", "email [person]", or "message [person] about [thing]".
---

Send a message to a contact via iMessage or email.

## Step 0: Read config

Read `~/.claude/admin-skills-config.md`:
- `scripts_dir` — path to scripts

## Step 1: Identify channel and contact

From Simon's instruction, extract:
- **Recipient** — name, phone number, or email address
- **Channel** — iMessage or email
  - If Simon says "text", "iMessage", "WhatsApp" → iMessage
  - If Simon says "email" → email
  - If ambiguous → ask: "iMessage or email?"
- **Content hint** — what the message is about (may be vague)

## Step 2: Look up contact if needed

If only a name is given and you need a phone number or email address:
```bash
~/.claude/skills-venv/bin/python3 [scripts_dir]/contacts.py "[name]"
```

## Step 3: Draft the message

Draft a short, natural message based on Simon's instruction. Present it clearly:

```
To: [name] ([channel])
---
[drafted message]
---
Send it, edit it, or tell me what to change.
```

Keep it concise and in Simon's voice — no formal sign-offs unless asked.

## Step 4: Send

Wait for Simon to confirm ("send it", "yes", "go") or provide edits.

**Send iMessage:**
Delete any existing body file first, then write fresh:
```bash
rm -f /tmp/admin-skills/imessage-body.txt
```
Then use the Write tool to create `/tmp/admin-skills/imessage-body.txt` with the message. Then:
```bash
osascript [scripts_dir]/send-imessage.applescript "[recipient]"
```
Recipient can be a phone number (+447...) or name as it appears in Contacts.

**Send email:**
Delete any existing body file first, then write fresh:
```bash
rm -f /tmp/admin-skills/email-body.txt
```
Then use the Write tool to create `/tmp/admin-skills/email-body.txt` with the body. Then:
```bash
osascript [scripts_dir]/send-email.applescript "[to@address.com]" "[Subject]"
```

## Step 5: Confirm

Report back: "Sent." — nothing more unless there's an error.

## Error handling

- If `send-imessage.applescript` fails with "Can't get buddy" — the name wasn't found in Contacts. Ask Simon for their phone number.
- If Mail can't send — check Mail.app is open and signed in.

## Tone

Efficient. Draft → confirm → send. Don't over-explain.
