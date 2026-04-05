# Admin Skills for Claude Code

Personal admin automation for macOS, built as [Claude Code](https://claude.ai/code) skills. These skills turn Claude into a **body double and activation partner** — surfacing one thing at a time, helping you start it, and staying present throughout.

Built for someone with ADHD, but useful for anyone who struggles with task activation, time blindness, or getting overwhelmed by admin. I'm always adjusting these as I tweak functionality, but the system has been fairly stable.

The whole approach is centred around the Apple ecosystem for now, and intentionally doesn't use any external APIs — avoiding credential hassles. It uses AppleScript where necessary (Mail.app) and Python for speed (Reminders, Calendar). There's nothing clever here: a bit of research, then skills and scripts in a K.I.S.S. approach that has grown organically.

The idea is to capture items in convenient ways depending on where I am — Siri, the iMac in the office, or the MacBook — so I can do it before I forget. Everything is centred around Reminders and Calendar, but instead of staring at a long list of todos and not being able to pick one, Claude Code suggests what gets done based on context.

* New reminders go into an Inbox and get sorted using `/sort-tasks`, where deadlines can be added with forward warning to allow for procrastination (e.g. buying birthday cards, gifts, tax returns, MOT)
* Emails are scanned and presented for different actions (file, delete, reply, create reminder)
* `/daily-checkin` is the key skill — it starts conversations about what needs doing
* A cron job on an always-on machine creates reminder nudges twice a day, which are cleaned up automatically. The plan is to move this to a remote Claude Code agent
* Different tasks are treated differently: online tasks are suggested as quick wins with low effort, regular domestic tasks are gently surfaced at the weekend
* `/help-me` is an attempt at deeper body doubling — breaking a task into small doable steps and staying present throughout

Not yet tested in Claude Desktop or Cowork. I use Claude Code CLI exclusively and haven't found the others as easy to work with — will try them eventually.

This is designed to work across multiple machines using iCloud Drive for shared configuration. See [folder-structure.md](folder-structure.md) for how skills, settings, and config are kept in sync across systems.

To avoid permission prompts, copy `settings.example.json` to `~/.claude/settings.json` and edit the paths.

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

**AppleScript (9)** — Mail.app automation:
`email-action.applescript` (unified: move, delete, reply, save-attachment), `scan-emails.applescript`, `get-email-body.applescript`, `get-email-bodies.applescript`, `search-email.applescript`, `send-email.applescript`, `send-imessage.applescript`, `create-mailbox.applescript`, `setup-email-folders.applescript`

---

## Setup

### Prerequisites

- macOS with Mail.app, Reminders, Calendar, Contacts configured with iCloud
- [Claude Code CLI](https://claude.ai/code) installed
- Python 3.10+

### 1. Clone and configure

```bash
git clone <this-repo> <your-preferred-location>
cd <your-preferred-location>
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

## Optional: iPhone Letter Capture

Photograph letters on your iPhone and have Claude Code read and process them on the Mac. Photos are saved to an iCloud Drive folder which syncs automatically.

### 1. Create the folder

On your Mac:
```bash
mkdir -p ~/Library/Mobile\ Documents/com~apple~CloudDocs/Documents/Claude-Inbox
```

This appears as **Documents > Claude-Inbox** in the Files app on iPhone.

### 2. Create the iPhone Shortcut

Open the **Shortcuts** app on your iPhone and create a new shortcut called **Snap Letter**:

1. **Take Photo** — opens the camera
2. **Get Current Date** — set format to Custom: `yyyy-MM-dd-HHmm`
3. **Save File** — save the photo to **iCloud Drive > Documents > Claude-Inbox** with filename `letter-[Current Date].jpg`

Add it to your Home Screen for one-tap access.

### 3. Usage

Photograph a letter on your phone. Next time you run `/daily-checkin` on the Mac, Claude will spot it:

```
You've got 1 letter(s) in the letter inbox — want to process them?
```

Claude reads the image, summarises the contents, suggests actions (create reminder, file it, phone someone), and files the photo to the appropriate folder under `~/Documents/` (e.g. `Health/Lisa/`, `Car/`, `Tax/`).

---

## Known Issues

- **Mail.app can become unresponsive** during heavy AppleScript usage. All scripts have per-operation timeouts (30-120s) and write diagnostic logs to `/tmp/admin-skills/`. If a script hangs, check the log.
- **Exchange folders cannot be created via AppleScript** — they appear locally only. iCloud and Gmail (IMAP) top-level folders work. Nested folders require the Mail.app UI or web app.
- **Message-ID matching uses `contains`** rather than exact match, to handle truncation of long IDs (e.g. Amazon). In rare cases this could match the wrong email if IDs share substrings.
- **Lookback scan capped at 75 emails** — increase `msgLimit` in `scan-emails.applescript` if needed.
- **iMessage is send-only** — reading message history requires Full Disk Access, which isn't appropriate for automated use.

---

## Roadmap

- **Attachment reading for images** — Claude reading support for photographed invoices/letters
- **Filing skill** — achieved via a short cut on the phone, which can be triggered by Siri or manually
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
