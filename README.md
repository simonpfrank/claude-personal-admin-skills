# Admin Skills for Claude Code

Personal admin automation for macOS, built as [Claude Code](https://claude.ai/code) skills. These skills turn Claude into a **body double and activation partner** — surfacing one thing at a time, helping you start it, and staying present throughout.

Built for someone with ADHD, but useful for anyone who struggles with task activation, time blindness, or getting overwhelmed by admin.

> **Tested with:** Claude Code CLI (macOS). Not yet tested with Claude Desktop.

---

## What's Included

### Skills (9)

| Skill | What it does |
|-------|-------------|
| `/daily-checkin` | Morning/evening focus — surfaces your ONE thing + today's list |
| `/email-scan` | Scan and triage emails — file, delete, action, create reminders |
| `/sort-tasks` | Sort Reminders Inbox — click to assign each item to the right list |
| `/remind-me` | Quick capture to Reminders (with optional due date, recurrence, or calendar event) |
| `/nudge` | Check what's overdue, fire a nudge reminder |
| `/priorities` | View or update your priority whiteboard (max 5 themes) |
| `/help-me` | Activation partner — start any task or project, one tiny step at a time |
| `/messages` | Send an iMessage or email without leaving Claude |
| `/admin` | List all skills |

### Scripts (26)

**Python (14)** — Reminders, Calendar, Contacts via EventKit/pyobjc:
`get-reminders.py`, `add-reminder.py`, `complete-reminder.py`, `move-reminder.py`, `update-reminder.py`, `set-due-date.py`, `get-calendar.py`, `add-calendar-event.py`, `check-staleness.py`, `nudge.py`, `get-last-scan.py`, `set-last-scan.py`, `read-attachment.py`, `contacts.py`

**AppleScript (12)** — Mail.app automation:
`scan-emails.applescript`, `get-email-body.applescript`, `get-email-bodies.applescript`, `move-email.applescript`, `delete-email.applescript`, `save-attachment.applescript`, `reply-email.applescript`, `search-email.applescript`, `send-email.applescript`, `send-imessage.applescript`, `create-mailbox.applescript`, `setup-email-folders.applescript`

---

## Setup

### Prerequisites

- macOS with Mail.app, Reminders, Calendar, Contacts configured with iCloud
- [Claude Code CLI](https://claude.ai/code) installed
- Python 3.10+

### 1. Clone and configure

```bash
git clone <this-repo> ~/Documents/dev/skills/admin
cd ~/Documents/dev/skills/admin
```

Copy the example config and fill in your values:

```bash
cp admin-skills-config.example.md ~/.claude/admin-skills-config.md
```

Edit `~/.claude/admin-skills-config.md`:
- Set `scripts_dir` to your clone's `scripts/` path
- Set your email account names (as they appear in Mail.app)
- Set your filing folder paths
- Set your Reminders list names

### 2. Create the Python venv

```bash
python3 -m venv ~/.claude/skills-venv
~/.claude/skills-venv/bin/pip install pyobjc-framework-EventKit pyobjc-framework-Contacts pdfplumber python-docx
```

### 3. Promote skills

Each skill must be copied to `~/.claude/skills/<name>/SKILL.md` for Claude Code to discover it:

```bash
for skill in daily-checkin email-scan sort-tasks remind-me nudge priorities help-me messages admin; do
    mkdir -p ~/.claude/skills/$skill
    cp skills/$skill/*.md ~/.claude/skills/$skill/SKILL.md
done
```

### 4. Create the memory file (optional)

```bash
touch ~/.claude/admin-skills-memory.md
```

Skills learn your preferences over time — email filing hints, reminder routing patterns. This file is created automatically when skills update it.

### 5. Set up Reminders lists

Create these lists in Apple Reminders under iCloud (or edit config to match your own):
Inbox, House, Car, Money, Health, Personal, Regular, Maybe, Waiting, Nudges

### 6. Test

```bash
claude
> /daily-checkin
```

---

## Architecture

```
this-repo/
├── skills/                     ← skill definitions (Markdown)
│   ├── daily-checkin/
│   │   └── daily-checkin.md
│   ├── email-scan/
│   │   └── email-scan.md
│   └── ...
├── scripts/                    ← Python + AppleScript helpers
├── admin-skills-config.example.md  ← config template
├── CLAUDE.md                   ← coding standards for this repo
└── README.md

~/.claude/
├── skills/                     ← promoted skills (Claude Code reads these)
│   ├── daily-checkin/SKILL.md
│   └── ...
├── admin-skills-config.md      ← your personal config (not in repo)
├── admin-skills-memory.md      ← learned preferences (not in repo)
└── skills-venv/                ← shared Python venv
```

Skills read config at runtime via `[scripts_dir]` and `[organisation]` template variables. No hardcoded paths in skill files or scripts.

### Why two languages?

- **Python + EventKit** for Reminders/Calendar — 10-100x faster than AppleScript, stable API
- **AppleScript** for Mail.app — the only option (MailKit is extension-only, no standalone API)

---

## Optional: Automatic Nudges

The `nudge.py` script can run on a schedule via macOS LaunchAgents. It picks the most overdue item and creates a timed Reminders notification.

```bash
bash scripts/install-nudge-agents.sh
```

This generates and installs LaunchAgents for 11:00am and 2:30pm daily. Only install on one machine to avoid duplicate notifications.

---

## Known Issues

- **Mail.app can become unresponsive** during heavy AppleScript usage. All scripts have per-operation timeouts (30-120s) and write diagnostic logs to `/tmp/admin-skills/`. If a script hangs, check the log.
- **Exchange folders cannot be created via AppleScript** — they appear locally only. iCloud and Gmail (IMAP) top-level folders work. Nested folders require the Mail.app UI or web app.
- **Message-ID matching uses `contains`** rather than exact match, to handle truncation of long IDs (e.g. Amazon). In rare cases this could match the wrong email if IDs share substrings.
- **Lookback scan capped at 75 emails** — increase `msgLimit` in `scan-emails.applescript` if needed.
- **iMessage is send-only** — reading message history requires Full Disk Access, which isn't appropriate for automated use.

---

## Roadmap

- **Attachment reading for images** — OCR support for photographed invoices/letters
- **Filing skill** — "I've got a letter" walk-through for physical + digital filing
- **Calendar scout** — check tomorrow's calendar, create backup Reminder alerts
- **Weekly review skill** — Sunday evening review of priorities, projects, recurring tasks
- **Claude Desktop testing** — verify all skills work in Claude Desktop, not just CLI

---

## Design Principles

1. **One thing at a time** — never present a list. Surface one item, deal with it, then next.
2. **Activation, not information** — help start doing, not just inform what needs doing.
3. **Warm presence, not productivity pressure** — body double tone, not project manager.
4. **No shame** — incomplete is data, not failure.
5. **Make it small** — "Let's just open the page" beats "Let's do your tax return."
6. **Context-aware** — business hours for phone calls, evenings for low-effort tasks, weekends for house stuff.
