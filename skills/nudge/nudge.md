---
description: "Check what's overdue and fire a nudge reminder, or see staleness report"
---

# Nudge

Surfaces the most overdue item from your reminders lists and creates a timed nudge in the Nudges list.

## Step 0: Read config

Read `~/.claude/admin-skills-config.md`:
- `scripts_dir` — path to scripts
- `reminders.staleness_lists` — which lists to check for overdue items

## When invoked

Run `check-staleness.py` with the lists from `staleness_lists` in config:

```bash
~/.claude/skills-venv/bin/python3 [scripts_dir]/check-staleness.py [staleness_lists]
```
(prefix with `~/.claude/skills-venv/bin/python3`)

**If output is `NONE`**: Tell Simon nothing is overdue — great. No nudge needed.

**If there are results**: Show them as a simple list:
```
Overdue items:
- Tax return (Money) — 2 days
- Call Owen / gardener (House) — 2 days
```

Then ask: "Fire a nudge for the top one, or pick a different one?" with options:
1. Top item (pre-selected)
2. Each other overdue item by name
3. Custom message
4. Skip / nothing needed

Once Simon picks, run with no args to auto-pick most overdue:
```bash
~/.claude/skills-venv/bin/python3 [scripts_dir]/nudge.py
```

Or with a specific message:
```bash
~/.claude/skills-venv/bin/python3 [scripts_dir]/nudge.py "Tax return — let's just log in and see where we are"
```

Confirm: "Nudge created — it'll appear in your Reminders now."

---

## Automatic nudges (LaunchAgents)

The iMac runs `nudge.py` automatically at 11:00am and 2:30pm daily via LaunchAgents. Those are installed on the iMac only — do not install on the MacBook.

The automatic nudge uses smart mode (no args) — same as running `nudge.py` with no message.
