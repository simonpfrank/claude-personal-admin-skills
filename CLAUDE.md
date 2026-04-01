# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Admin Skills

Skills in this category handle personal admin, macOS automation, productivity, and life management tasks.

## Languages & Tools

- **Primary**: Markdown (`.md`) for skill instructions
- **AppleScript** (`.applescript`): macOS automation — Mail, Finder, etc.
- **Python** (`.py`): Reminders, Calendar (via EventKit/pyobjc), data processing, file manipulation
- Skills invoke scripts via `osascript /path/to/script.applescript` or `python3 /path/to/script.py`

## Tech Choice Rule

- **Reminders / Calendar**: Python + EventKit (pyobjc). Never AppleScript — Python is 10–100x faster.
- **Mail.app**: AppleScript only. MailKit is an extension-only framework and cannot be used in standalone scripts.
- **Shared venv**: `~/.claude/skills-venv/` — always activate with `source ~/.claude/skills-venv/bin/activate` before running Python scripts.

## Mandatory Workflow (follow in this order — no skipping)

### Before writing anything
- State what you are about to do before doing it
- Read `admin-skills-plan.md` to understand current state
- Check for existing scripts in the relevant skill folder — **never write a script without checking what already exists**

### Script first
- Identify what data or action is needed
- If an existing script already does it, use it — do not write a duplicate
- If not: write the script → run it → show the actual output → confirm it is correct
- Scripts must return values the model can use directly — no raw epoch timestamps or values requiring further calculation
- No stubs — never write a placeholder script that pretends to work

### Skill file last
- Only update or write the skill `.md` after every script it references has been tested and confirmed working
- Never reference a script path in a skill file before that script works

### Session handoff
- At the end of every work session, update the top of `admin-skills-plan.md` with:
  - What was completed
  - The single next step to take when resuming
  - Any blockers or open questions

## Hard Rules — No Exceptions

- **No `osascript -e` inline commands** — every AppleScript goes in a `.applescript` file
- **No `python3 -c` inline commands** — every Python computation goes in a `.py` file
- **No chained commands in skill bash blocks** — never use `&&`, `||`, `|`, or `echo` between script calls. Each script call must be its own separate Bash tool invocation. Chaining triggers Claude Code's "quoted characters in flag names" security check and causes permission prompts even for pre-approved scripts.
- **No building on unproven foundations** — step N+1 only after step N is verified working
- **Never guess at folder, list, or account names** — check they exist before referencing them
- **Never claim a script works without having run it** — show actual output, not expected output

## Python Script Standards

- Type hints on all functions including return types
- Max 50 lines per function
- Never use `subprocess` with `shell=True`
- No commented-out code — delete it
- Import order: stdlib → third-party → local (blank line between groups)
- Google-style docstring on every function: Args / Returns / Raises

## AppleScript Standards

- Test in Script Editor before wiring into a skill
- Accept arguments via `on run argv` — never hardcode values that should be parameters
- Return a single clean value the skill can use directly — not a block of text requiring parsing

## Conventions

- Scripts live alongside the skill `.md` in the same skill folder
- Skills use directory format: `~/.claude/skills/skill-name/SKILL.md` (flat `.md` symlinks are not discovered)
- Skill promotion: copy the `.md` to `~/.claude/skills/skill-name/SKILL.md`; scripts go to the same folder or a shared location referenced by absolute path
