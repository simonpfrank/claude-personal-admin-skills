---
name: email-scan
description: >
  Scans recent emails, identifies which ones need action or filing, and offers to create
  reminders. Use when Simon says "scan emails", "check emails", "any emails need
  action", "scan last 3 days", "check this week's emails", "scan since Monday",
  or when daily-checkin suggests an email scan is due.
---

Two modes: **catchup** (since last scan) and **lookback** (historical period). Different flows for each.

---

## Step 0: Read config and memory

Read both files in parallel:

**Config** — `~/.claude/admin-skills-config.md`:
- `accounts` list — name and type for each account (`exchange`, `icloud`, `imap`)
- `filing_account` — which account holds the filing folders
- `filing_folders` list
- `scripts_dir` — path to scripts
- `organisation` path — used for PDF saves

**Memory** — `~/.claude/admin-skills-memory.md`:
- `Email Filing` hints (keyword → folder mappings)

Keep all of this in context for the entire session. Do not re-read mid-session.

If Simon wants to file to a folder that isn't in the config list: offer to create it. The approach depends on account type (from config):
- **Exchange**: cannot create server-synced folders via AppleScript — guide Simon to OWA (see Step 4 below)
- **iCloud / Google (IMAP)**: top-level folders only can be created via `create-mailbox.applescript`. Nested folders (e.g. `Inbox/Filing/X`) require Mail.app UI or the web app (iCloud.com / gmail.com)

---

## Step 1: Determine mode

**Catchup mode** (default — no time period specified):
- Get seconds since last scan:
  ```bash
  ~/.claude/skills-venv/bin/python3 [scripts_dir]/get-last-scan.py
  ```
  Returns seconds elapsed as an integer (86400 if never scanned). Use this number directly as [SECONDS] in the scan command.
- → Go to **Catchup Flow** below.

**Lookback mode** (time period specified, e.g. "go back a month", "last 2 weeks"):
- Convert the period to seconds:
  1 hour = 3600, 1 day = 86400, 3 days = 259200, 1 week = 604800, 2 weeks = 1209600, 1 month = 2592000
- Do NOT update the last-scan timestamp — this is a historical scan, not a catchup.
- → Go to **Lookback Flow** below.

---

# Catchup Flow

Small number of emails (typically <10). Full triage: file, delete, action, skip.

## Catchup Step 1: Get emails and reminders (run in parallel)

**Emails:**
```bash
osascript [scripts_dir]/scan-emails.applescript [SECONDS]
```
If output is empty or the command times out, run `cat /tmp/admin-skills/scan-emails.log` and report the last logged line to Simon before doing anything else.

**All current reminders** (so you can match emails against things we're waiting on):
```bash
~/.claude/skills-venv/bin/python3 [scripts_dir]/get-reminders.py
```

The scan output includes an `Account:` field for each email — parse and store this alongside each email's Message-ID. It must be passed to all subsequent move/delete/reply operations. Never assume the account — always use what the scan returned.

Use the reminders context when classifying emails. If an email clearly relates to an existing reminder (e.g. a delivery update for an order we're tracking, a reply about something we're waiting on), note this when presenting the email and pre-suggest "Action".

## Catchup Step 2: Batch triage via AskUserQuestion

Present emails in batches of up to 4 using the **AskUserQuestion** tool. Each email is one question:

- **header**: short sender name (max 12 chars, e.g. "Amazon", "HMRC")
- **question**: subject line (trimmed if long)
- **options** — always these four, but reorder so the most likely choice is first:
  - **File to [folder]** — pick the best match from the `filing_folders` list in config. Show the folder name in the option label, e.g. "File to Purchases" or "File to Car". For Purchases, append "(+ delivery reminder)".
  - **Action** — "Needs discussion"
  - **Skip** — "Leave in inbox"
  - **Delete** — "Remove from inbox"

**Memory lookup (check first):** Before presenting options for each email, check if the sender address or name contains any keyword from the `Email Filing` hints loaded in Step 0. If a match is found, make that the pre-selected folder and label the option "File to [folder] (remembered)".

**Folder selection guide (use when no memory match):**
Use the `filing_folders` list from config. Match by the folder's leaf name:
- Order confirmations, dispatch notices, delivery updates → Purchases (+ delivery reminder)
- Car insurance, MOT, road tax, vehicle-related → Car
- GP, prescriptions, health appointments → Health
- Utilities, home insurance, council, maintenance → House
- Tax, HMRC, pension, banking, financial statements → Tax
- Everything else worth keeping → Processed

**Reordering guide:**
- Order/delivery emails → File first
- Newsletters, marketing, spam, social notifications → Delete first
- Statements, policies, important correspondence, replies → Action first
- Everything else → Skip first

If >4 emails, present multiple rounds of AskUserQuestion. Process each batch before showing the next.

## Catchup Step 3: Process simple labels

After each batch, immediately process:

**File:**
Move to the folder pre-selected during triage. Pass the `Account:` value from the scan output — NOT the filing_account from config. The email must be found in the account it was scanned from.
```bash
osascript [scripts_dir]/email-action.applescript move "[MESSAGE_ID]" "[SENDER]" "[SUBJECT_FRAGMENT]" "[SCANNED_ACCOUNT]" "" "[SELECTED_FOLDER]"
```
If the script returns a line starting with `ERROR:`, report it to Simon immediately — do not retry silently.
If the selected folder is `Inbox/Filing/Purchases`, also create a delivery reminder:
```bash
~/.claude/skills-venv/bin/python3 [scripts_dir]/add-reminder.py "Parcel arriving — [ITEM/SENDER]" "Personal"
```
Include tracking number and Message-ID in the reminder notes if available.

**Delete:**
Pass the `Account:` value from the scan output.
```bash
osascript [scripts_dir]/email-action.applescript delete "[MESSAGE_ID]" "[SENDER]" "[SUBJECT_FRAGMENT]" "[SCANNED_ACCOUNT]" ""
```
If the script returns a line starting with `ERROR:`, report it to Simon immediately — do not retry silently.

**Skip:** do nothing, move on.

**Update memory:** After processing each batch, update `~/.claude/admin-skills-memory.md` for any filing decisions made:
- New sender filed (no existing hint) → add `- keyword: folder` under `## Email Filing`
- Sender filed to a different folder than memory suggested → update the existing line
- Memory matched and was correct → no change needed
Use the most identifying part of the sender address as the keyword (e.g. `amazon` from `auto-confirm@amazon.co.uk`). Only add confident patterns — not one-off senders.

## Catchup Step 4: Action conversations

For each email labelled "action", fetch the body then present it with a brief summary. Let Simon give freeform instructions.

**Fetch body** (calculate seconds_ago from the email's date in the scan output):
```bash
osascript [scripts_dir]/get-email-body.applescript "[SUBJECT_FRAGMENT]" [SECONDS_AGO]
```

Handle whatever Simon asks — common patterns:

**Reply to the email:**
Draft a reply based on Simon's instruction. Present it:
```
Reply to [sender]:
---
[drafted reply]
---
Send it, edit it, or tell me what to change.
```
Once confirmed:
1. Delete any existing body file first, then write fresh:
```bash
rm -f /tmp/admin-skills/reply-body.txt
```
Then **use the Write tool** to create `/tmp/admin-skills/reply-body.txt` with the reply body.
2. Then call the script (always pass all three identifiers + account):
```bash
osascript [scripts_dir]/email-action.applescript reply "[MESSAGE_ID]" "[SENDER_EMAIL]" "[SUBJECT_FRAGMENT]" "[SCANNED_ACCOUNT]" ""
```
If the email has been filed to a specific folder:
```bash
osascript [scripts_dir]/email-action.applescript reply "[MESSAGE_ID]" "[SENDER_EMAIL]" "[SUBJECT_FRAGMENT]" "[SCANNED_ACCOUNT]" "[MAILBOX]"
```

**Create a new reminder:**
```bash
~/.claude/skills-venv/bin/python3 [scripts_dir]/add-reminder.py "[TITLE]" "[LIST]" "[DUE_DATE]"
```
Extract key facts from the email body (amounts, dates, refs, deadlines) + Message-ID into notes.

**Update an existing reminder:**
```bash
~/.claude/skills-venv/bin/python3 [scripts_dir]/update-reminder.py "[NAME_FRAGMENT]" --title "[NEW_TITLE]" --append-notes "[NEW_INFO]"
```

**Mark an existing reminder done:**
```bash
~/.claude/skills-venv/bin/python3 [scripts_dir]/complete-reminder.py "[NAME_FRAGMENT]"
```

**Save an attachment to a folder:**
```bash
osascript [scripts_dir]/email-action.applescript save-attachment "[MESSAGE_ID]" "[SENDER]" "[SUBJECT_FRAGMENT]" "[SCANNED_ACCOUNT]" "" "[FOLDER_PATH]"
```
Creates the folder if it doesn't exist. By default skips inline images (png/jpg/gif). Use `"pdf"` as the filter arg, or `"all"` for everything:
```bash
osascript [scripts_dir]/email-action.applescript save-attachment "[MESSAGE_ID]" "[SENDER]" "[SUBJECT_FRAGMENT]" "[SCANNED_ACCOUNT]" "" "[FOLDER_PATH]" "pdf"
```

**Read an attachment** (to extract data like amounts, dates, references):
1. Save to temp:
```bash
osascript [scripts_dir]/email-action.applescript save-attachment "[MESSAGE_ID]" "[SENDER]" "[SUBJECT_FRAGMENT]" "[SCANNED_ACCOUNT]" "" "/tmp/admin-skills/attachments"
```
2. For PDF or Word attachments — extract text:
```bash
~/.claude/skills-venv/bin/python3 [scripts_dir]/read-attachment.py "/tmp/admin-skills/attachments/[FILENAME]"
```
3. For image attachments (PNG/JPG) — use the Read tool directly on `/tmp/admin-skills/attachments/[FILENAME]` to view the image.
4. Use the extracted content to enrich reminders. If an existing reminder already covers this item (e.g. "Pay Jude"), use `update-reminder.py` to modify its title with the extracted data (e.g. "Pay Jude — £240") — don't create a duplicate.

**Look up a previously filed email** (to read its body or attachment after it's been moved out of inbox):
1. Search a filing folder:
```bash
osascript [scripts_dir]/search-email.applescript "[SEARCH_TERM]" 3 "[MAILBOX]" "[ACCOUNT]"
```
2. Fetch body from a filing folder:
```bash
osascript [scripts_dir]/get-email-body.applescript "[SUBJECT_FRAGMENT]" [SECONDS_AGO] "[MAILBOX]" "[ACCOUNT]"
```
3. Save attachment from a filing folder:
```bash
osascript [scripts_dir]/email-action.applescript save-attachment "[MESSAGE_ID]" "[SENDER]" "[SUBJECT_FRAGMENT]" "[ACCOUNT]" "[MAILBOX]" "/tmp/admin-skills/attachments" "all"
```
Then read with `read-attachment.py` or the Read tool (for images) as above.

**File to a category** (use a folder from the config list):
```bash
osascript [scripts_dir]/email-action.applescript move "[MESSAGE_ID]" "[SENDER]" "[SUBJECT_FRAGMENT]" "[SCANNED_ACCOUNT]" "" "Inbox/Filing/[CATEGORY]"
```

**File to Processed (catch-all):**
```bash
osascript [scripts_dir]/email-action.applescript move "[MESSAGE_ID]" "[SENDER]" "[SUBJECT_FRAGMENT]" "[SCANNED_ACCOUNT]" "" "Inbox/Filing/Processed"
```

**Create a new folder (if none of the existing folders fit):**
Use AskUserQuestion: "Inbox/Filing/[Name] doesn't exist — I'd suggest creating it. Shall I?" — options: Yes / Rename it / No, use Processed.

Once confirmed, the approach depends on account type (from config):

**Exchange:**
AppleScript cannot create server-synced Exchange folders. Guide Simon:
> "Go to outlook.com → right-click Inbox/Filing → New Folder → name it [Name]. Tell me when done."

**iCloud / Google (IMAP):**
Nested folders (e.g. `Inbox/Filing/X`) cannot be created via AppleScript either — only top-level folders work. Guide Simon:
> "Open Mail.app → right-click the [account] account → New Mailbox → set location to [account] → name it [Name]. Or create it at [web app]. Tell me when done."
> (iCloud web: iCloud.com → Mail → gear icon → New Folder. Gmail: gmail.com → Labels → Create new.)

Once Simon confirms the folder exists, add it to `~/.claude/admin-skills-config.md` under `filing_folders`, inserted alphabetically.

After handling each action email, ask: "Reply, file it, or leave it?" — then move on to the next.

## Catchup Step 5: Finish

Update the timestamp:
```bash
~/.claude/skills-venv/bin/python3 [scripts_dir]/set-last-scan.py
```

Summary:
```
Done — [N] emails: [X] filed, [Y] deleted, [Z] actioned, [W] skipped.
```

---

# Lookback Flow

Potentially many emails. Purpose: find missed actionable items only. No filing, no deleting (unless Simon asks).

## Lookback Step 1: Scan headers and get reminders (run in parallel)

**Emails:**
```bash
osascript [scripts_dir]/scan-emails.applescript [SECONDS]
```

**All current reminders:**
```bash
~/.claude/skills-venv/bin/python3 [scripts_dir]/get-reminders.py
```

## Lookback Step 2: Pick action candidates

Read through all email headers (sender + subject) and identify **action candidates** — emails that look like they might need a human decision:
- Personal emails from real people
- Bills, invoices, statements
- Official correspondence (HMRC, council, insurance, etc.)
- Replies to things Simon sent
- Anything that relates to an existing reminder

**Skip** (don't present): marketing, newsletters, social notifications, order confirmations, dispatch notices, spam, automated alerts.

Present the candidates as a numbered list:
```
Found [N] emails in the last [period]. [X] look like they might need action:

 1. HMRC — Tax return confirmation (3 Mar)
 2. Direct Line — Policy renewal notice (8 Mar)
 3. Jules — Sailing dates (15 Mar)
 4. GP Surgery — Appointment reminder (18 Mar)
 ...
```

## Lookback Step 3: Simon responds with mixed instructions

Simon can give any combination of instructions in one response. Bare numbers mean "investigate" (needs body fetch). Other numbers get immediate actions:

```
3
file: 5, 6
save pdf: 2, 4
delete: 8, 9
```

Supported instructions:
- **[numbers]** — investigate these (body fetch + verdict in next step)
- **file: [numbers]** — file to `Inbox/Filing/Processed` (or a named folder from config if specified, e.g. "file tax: 5" → `Inbox/Filing/Tax`)
- **save pdf: [numbers]** — save PDF attachments to `[organisation]` (from config)
- **read: [numbers]** — save attachment to temp, extract text (PDF/Word via `read-attachment.py`, images via Read tool), report contents
- **delete: [numbers]** — delete from inbox
- **all** — investigate all candidates

Process the immediate actions (file, save pdf, delete) right away in parallel. Always use the `Account:` value from the scan output — not the filing_account from config.

```bash
osascript [scripts_dir]/email-action.applescript move "[MESSAGE_ID]" "[SENDER]" "[SUBJECT_FRAGMENT]" "[SCANNED_ACCOUNT]" "" "Inbox/Filing/[CATEGORY]"
```
```bash
osascript [scripts_dir]/email-action.applescript save-attachment "[MESSAGE_ID]" "[SENDER]" "[SUBJECT_FRAGMENT]" "[SCANNED_ACCOUNT]" "" "[FOLDER_PATH]" "pdf"
```
```bash
osascript [scripts_dir]/email-action.applescript delete "[MESSAGE_ID]" "[SENDER]" "[SUBJECT_FRAGMENT]" "[SCANNED_ACCOUNT]" ""
```
If any script returns a line starting with `ERROR:`, report it immediately — do not retry silently.

Confirm what was done, then proceed to body fetch for the investigate items only.

Anything not mentioned = no action needed (will appear in the ignore list at verdict stage).

## Lookback Step 4: Batch body fetch

Only for the "investigate" numbers. Fetch all bodies in one call:

```bash
osascript [scripts_dir]/get-email-bodies.applescript "subject1|||seconds_ago1|||subject2|||seconds_ago2|||..."
```

Each pair is subject_fragment and seconds_ago (calculated from the email's date in the scan output), separated by `|||`.

Bodies are returned separated by `===EMAIL_SEPARATOR===`.

## Lookback Step 5: Present verdicts

Based on the body content and existing reminders, split the investigated emails into two lists:

**I'll create these:**
For each, propose a specific action:
- "Create reminder: [proposed title + key details from body]" — with suggested list and due date if apparent
- "Create calendar event: [proposed details]"
- "Reminder to reply: [what they're asking + key context]"
- "Update reminder '[existing reminder name]': [what to add from this email]"

**No action needed:**
For each, one line of evidence why:
- "Marketing disguised as personal"
- "Informational only — no response needed"
- "Already handled — [reason]"
- "Duplicate of [other email]"

Present like this:
```
I'll create these:
- Reminder: "Chase HMRC re tax return — ref 1234567, letter dated 3 Mar" → Money, due: next Friday
- Reminder: "Reply to Jules re sailing — he asked about wetsuit sizes" → Personal
- Update reminder "Direct Line renewal": add "renewal quote £340, expires 15 Apr"

No action needed:
- GP Surgery — automated appointment confirmation, already in calendar

Any changes, or shall I go ahead?
```

Simon responds freeform to adjust. "Go ahead" = proceed. Only speak up for exceptions.

## Lookback Step 6: Batch process

Create all reminders, calendar events, and reminder updates in one batch:

```bash
~/.claude/skills-venv/bin/python3 [scripts_dir]/add-reminder.py "[TITLE]" "[LIST]" "[DUE_DATE]"
```
```bash
~/.claude/skills-venv/bin/python3 [scripts_dir]/update-reminder.py "[NAME_FRAGMENT]" --append-notes "[NEW_INFO]"
```
```bash
~/.claude/skills-venv/bin/python3 [scripts_dir]/add-calendar-event.py "[TITLE]" "[START]" "[END]"
```

Extract key facts from email bodies into reminder notes: amounts, dates, reference numbers, deadlines, contact details.

## Lookback Step 7: Summary

```
Done — reviewed [X] emails from the last [period]. [Y] filed, [Z] deleted, [W] reminders created/updated.
```

Do NOT update the last-scan timestamp — lookback is historical, not catchup.

---

## Tone

Crisp and efficient. Catchup mode: the batch UI does the heavy lifting. Lookback mode: Claude does the filtering, Simon reviews exceptions. In both modes, listen to what Simon wants and do it. If ambiguous, surface it rather than guessing wrong.
