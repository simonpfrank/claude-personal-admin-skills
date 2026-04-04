# Admin Skills Config — Example
#
# Copy this to ~/.claude/admin-skills-config.md and fill in your values.
# This file ships in the repo. Your personal copy is gitignored.

## Email
- accounts:
  - name: YOUR_EXCHANGE_ACCOUNT_NAME   # as it appears in Mail.app sidebar
    type: exchange
    primary: true
  - name: YOUR_ICLOUD_ACCOUNT_NAME     # e.g. "iCloud"
    type: icloud
  - name: YOUR_GOOGLE_ACCOUNT_NAME     # e.g. "Google" or "Gmail"
    type: imap
- filing_account: YOUR_EXCHANGE_ACCOUNT_NAME   # which account holds the filing folders
- filing_folders:
  - Inbox/Filing/Car
  - Inbox/Filing/Health
  - Inbox/Filing/House
  - Inbox/Filing/Processed
  - Inbox/Filing/Purchases
  - Inbox/Filing/Tax

## Known Limitations
- **New folder creation (Exchange)**: AppleScript cannot create server-synced Exchange folders.
  To create a new filing folder: go to outlook.com → right-click Inbox/Filing → New Folder →
  name it → tell the skill "done" and it will update this config.
- **New folder creation (iCloud / Google IMAP)**: Top-level folders can be created via
  AppleScript and sync correctly. Nested folders (e.g. Inbox/Filing/X) cannot — use Mail.app UI
  or the web app (iCloud.com / gmail.com).

## Filing Paths
- organisation: ~/Documents/organisation
- documents: ~/Documents
- claude_inbox: ~/Library/Mobile Documents/com~apple~CloudDocs/Documents/Claude-Inbox   # iCloud Drive folder for iPhone photo capture

## Scripts
- scripts_dir: /path/to/your/skills/admin/scripts

## Calendar
- calendar_name: Calendar   # name of your primary iCloud calendar

## Reminders
- lists: Inbox, House, Car, Money, Health, Personal, Regular, Maybe, Waiting
- staleness_lists: Regular, House, Car, Money
