-- create-mailbox.applescript
-- Creates a top-level mailbox in an IMAP account (iCloud or Gmail).
-- Only works for top-level folders — nested folders (e.g. Inbox/Filing/X) cannot be
-- created via AppleScript even on IMAP. Use Mail.app UI or the web app for those.
--
-- Exchange accounts: always fails — AppleScript cannot create server-synced Exchange folders.
-- Use OWA (outlook.com) instead.
--
-- Usage:   osascript create-mailbox.applescript <folder_name> <account_name>
-- Example: osascript create-mailbox.applescript "Archive" "iCloud"
-- Returns: "Created: Archive" on success, or an error string.

on run argv
	if (count of argv) < 2 then
		return "Usage: osascript create-mailbox.applescript <folder_name> <account_name>"
	end if

	set folderName to item 1 of argv
	set accountName to item 2 of argv

	tell application "Mail"
		-- Find the account
		set theAccount to missing value
		repeat with acc in accounts
			if name of acc is accountName then
				set theAccount to acc
				exit repeat
			end if
		end repeat

		if theAccount is missing value then
			return "ERROR: Account not found: " & accountName
		end if

		-- Check account type — Exchange cannot create synced folders via AppleScript
		set accClass to class of theAccount as string
		if accClass contains "exchange" then
			return "EXCHANGE: Cannot create folders via AppleScript for Exchange accounts. Use OWA (outlook.com) instead."
		end if

		-- Check folder doesn't already exist
		repeat with mb in mailboxes of theAccount
			if name of mb is folderName then
				return "EXISTS: " & folderName
			end if
		end repeat

		-- Create top-level folder
		try
			make new mailbox with properties {name: folderName} at theAccount
			return "Created: " & folderName
		on error errMsg
			return "ERROR: " & errMsg
		end try
	end tell
end run
