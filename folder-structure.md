# Folder Structure — Multi-Machine Setup

This system is designed to work across multiple Macs using iCloud Drive to keep skills in sync. Here's how the pieces fit together.

## What lives where

### This repo (cloned to each machine)

```
<your-clone-location>/
├── skills/                         ← skill source files
│   ├── daily-checkin/daily-checkin.md
│   ├── email-scan/email-scan.md
│   ├── sort-tasks/sort-tasks.md
│   ├── remind-me/remind-me.md
│   ├── nudge/nudge.md
│   ├── priorities/priorities.md
│   ├── help-me/help-me.md
│   ├── messages/messages.md
│   └── admin/admin.md
├── scripts/                        ← Python + AppleScript helpers
│   ├── *.py
│   └── *.applescript
├── admin-skills-config.example.md  ← config template
├── settings.example.json           ← permissions template
├── CLAUDE.md                       ← coding standards
└── README.md
```

### Claude Code config (`~/.claude/` — symlinked to iCloud Drive)

The key trick for multi-machine sync: most of `~/.claude/` is symlinked to an iCloud Drive folder. This means skills, settings, plans, and projects sync automatically across all Macs — no manual copying.

**iCloud Drive source (the real files):**
```
~/Library/Mobile Documents/com~apple~CloudDocs/claude-config/
├── skills/                         ← promoted skills (Claude Code reads these)
│   ├── daily-checkin/SKILL.md
│   ├── email-scan/SKILL.md
│   └── ...
├── settings.json                   ← permissions
├── CLAUDE.md                       ← global instructions
├── plans/                          ← plan files
├── plugins/                        ← enabled plugins
└── projects/                       ← project-specific memory
```

**Symlinks in `~/.claude/` (pointing to iCloud Drive):**
```
~/.claude/
├── skills -> ~/Library/Mobile Documents/.../claude-config/skills
├── settings.json -> ~/Library/Mobile Documents/.../claude-config/settings.json
├── CLAUDE.md -> ~/Library/Mobile Documents/.../claude-config/CLAUDE.md
├── plans -> ~/Library/Mobile Documents/.../claude-config/plans
├── plugins -> ~/Library/Mobile Documents/.../claude-config/plugins
├── projects -> ~/Library/Mobile Documents/.../claude-config/projects
├── skills-venv/                    ← local per-machine (NOT symlinked)
├── admin-skills-config.md          ← personal config (not in repo)
└── admin-skills-memory.md          ← learned preferences (not in repo)
```

**What this gives you:** promote a skill on one Mac, it appears on all others within seconds. Change a permission, it applies everywhere. No per-machine maintenance.

**What stays local:** the Python venv (`skills-venv/`) must be created on each machine — pyobjc compiles native binaries that are specific to the CPU architecture (ARM for Apple Silicon, x86 for Intel). A venv created on an M-series Mac won't work on an Intel Mac and vice versa. Run `python3 -m venv` and `pip install` separately on each machine.

**Config note:** `admin-skills-config.md` stays local too — `scripts_dir` may differ if the repo is cloned to a different path on each machine.

### Personal data (synced via iCloud)

```
~/Documents/organisation/           ← iCloud Drive (syncs across devices)
├── priorities.md                   ← priority whiteboard
├── .last-email-scan                ← timestamp of last email scan
└── ...

~/Library/Mobile Documents/com~apple~CloudDocs/Documents/
└── Claude-Inbox/                   ← letter photos from iPhone Shortcut
    └── processed/                  ← processed letters (moved here after filing)
```

### Document filing (local)

```
~/Documents/
├── Health/
│   └── Lisa/                       ← e.g. wheelchair-service-appointment-2026-04-23.jpg
├── Car/
├── Money/
├── Tax/
├── House/
└── Personal/
```

## Setting up a new machine

### If you already have a machine set up (iCloud sync approach)

If you've already set up the iCloud symlinks on another Mac, most of the work is done — skills, settings, plans, and projects sync automatically. You just need:

1. **Clone the repo** to `<your-clone-location>/`

2. **Symlink `~/.claude/` to iCloud Drive** (if not already done by iCloud sync):
   ```bash
   mkdir -p ~/.claude
   ICLOUD=~/Library/Mobile\ Documents/com~apple~CloudDocs/claude-config
   for item in skills settings.json CLAUDE.md plans plugins projects; do
       ln -sf "$ICLOUD/$item" ~/.claude/$item
   done
   ```
   After this, skills and settings from your other Mac are immediately available.

3. **Create the venv** (must be done per-machine — binaries aren't portable):
   ```bash
   python3 -m venv ~/.claude/skills-venv
   ~/.claude/skills-venv/bin/pip install pyobjc-framework-EventKit pyobjc-framework-Contacts pdfplumber python-docx
   ```

4. **Copy config** (paths may differ per machine):
   ```bash
   cp admin-skills-config.example.md ~/.claude/admin-skills-config.md
   ```
   Edit `scripts_dir` to match this machine's repo location.

5. **Test:** `claude` → `/daily-checkin`

### Fresh setup (no existing machine)

1. **Clone the repo** to `<your-clone-location>/`

2. **Create the iCloud config folder and symlinks:**
   ```bash
   ICLOUD=~/Library/Mobile\ Documents/com~apple~CloudDocs/claude-config
   mkdir -p "$ICLOUD/skills" "$ICLOUD/plans" "$ICLOUD/plugins" "$ICLOUD/projects"
   mkdir -p ~/.claude
   for item in skills plans plugins projects; do
       ln -sf "$ICLOUD/$item" ~/.claude/$item
   done
   ln -sf "$ICLOUD/settings.json" ~/.claude/settings.json
   ```

3. **Create the venv:**
   ```bash
   python3 -m venv ~/.claude/skills-venv
   ~/.claude/skills-venv/bin/pip install pyobjc-framework-EventKit pyobjc-framework-Contacts pdfplumber python-docx
   ```

4. **Copy config and settings from templates:**
   ```bash
   cp admin-skills-config.example.md ~/.claude/admin-skills-config.md
   cp settings.example.json ~/.claude/settings.json
   ```
   Edit both: replace paths and `YOUR_USERNAME` with your values.

5. **Promote skills:**
   ```bash
   for skill in daily-checkin email-scan sort-tasks remind-me nudge priorities help-me messages admin; do
       mkdir -p ~/.claude/skills/$skill
       cp skills/$skill/*.md ~/.claude/skills/$skill/SKILL.md
   done
   ```

6. **Create Reminders lists** in Apple Reminders (iCloud):
   Inbox, House, Car, Money, Health, Personal, Regular, Maybe, Waiting, Nudges

7. **Test:**
   ```bash
   claude
   > /daily-checkin
   ```

## Keeping machines in sync

- **Skills, settings, plans:** synced automatically via iCloud Drive symlinks — promote a skill on one Mac and it's live on all others
- **Skills from repo:** after editing a skill in the repo, re-run the promote step on any one machine — iCloud handles the rest
- **Config:** `admin-skills-config.md` is per-machine (paths may differ), but the structure is the same
- **Memory:** `admin-skills-memory.md` is per-machine — learned preferences don't sync automatically. You could symlink it to iCloud Drive if you want shared memory
- **Venv:** must be created separately on each machine (compiled binaries aren't portable)
- **Reminders, Calendar, Contacts:** sync via iCloud automatically
- **Email:** Mail.app syncs via Exchange/IMAP — same view on all machines
- **Nudge agents:** only install on ONE machine (`bash scripts/install-nudge-agents.sh`) to avoid duplicate notifications

## iPhone integration

- **Reminders + Calendar** sync via iCloud — changes made by scripts appear on the phone immediately
- **Letter capture:** iPhone Shortcut "Snap Letter" saves photos to `iCloud Drive/Documents/Claude-Inbox/`, processed by Claude Code on the Mac
- **Siri:** "Hey Siri, remind me to..." adds to the Reminders Inbox, sorted later via `/sort-tasks`
