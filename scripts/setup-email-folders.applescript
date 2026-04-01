-- setup-email-folders.applescript
-- Creates any missing email filing folders from admin-skills-config.md.
-- Usage: osascript setup-email-folders.applescript <account_name> <folder1> <folder2> ...
-- Example: osascript setup-email-folders.applescript "iCloud" "Inbox/Filing/Car" "Inbox/Filing/Tax"
--
-- NOTE: For Exchange accounts, folders created via AppleScript do NOT sync to the server.
-- This script is primarily useful for iCloud and Gmail (IMAP) accounts.
-- Exchange users: create folders in OWA (outlook.com) instead.

on run argv
	if (count of argv) < 2 then
		return "Usage: osascript setup-email-folders.applescript <account_name> <folder1> [folder2 ...]"
	end if

	set accountName to item 1 of argv
	set foldersToCreate to items 2 through (count of argv) of argv

	tell application "Mail"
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

		-- Detect Exchange accounts — folders created via AppleScript do NOT sync
		try
			set acctType to (account type of theAccount) as string
			if acctType contains "Exchange" or acctType contains "exchange" then
				return "EXCHANGE: Account '" & accountName & "' is Exchange — folders created via AppleScript won't sync. Create them at outlook.com instead."
			end if
		end try

		set created to {}
		set alreadyExisted to {}

		repeat with folderPath in foldersToCreate
			set pathParts to my splitString(folderPath as string, "/")
			set currentMailbox to missing value

			repeat with i from 1 to count of pathParts
				set partName to item i of pathParts

				if i is 1 then
					-- Top-level: find in account mailboxes
					set found to false
					repeat with mb in mailboxes of theAccount
						if name of mb is partName then
							set currentMailbox to mb
							set found to true
							exit repeat
						end if
					end repeat
					if not found then
						set currentMailbox to make new mailbox with properties {name: partName} at theAccount
					end if
				else
					-- Nested: find in current mailbox's children
					set found to false
					repeat with mb in mailboxes of currentMailbox
						if name of mb is partName then
							set currentMailbox to mb
							set found to true
							exit repeat
						end if
					end repeat
					if not found then
						set currentMailbox to make new mailbox with properties {name: partName} at currentMailbox
						if i is (count of pathParts) then
							set end of created to folderPath
						end if
					else
						if i is (count of pathParts) then
							set end of alreadyExisted to folderPath
						end if
					end if
				end if
			end repeat
		end repeat

		set report to ""
		if (count of created) > 0 then
			set report to report & "Created:" & return
			repeat with f in created
				set report to report & "  " & f & return
			end repeat
		end if
		if (count of alreadyExisted) > 0 then
			set report to report & "Already existed:" & return
			repeat with f in alreadyExisted
				set report to report & "  " & f & return
			end repeat
		end if
		if report is "" then
			set report to "Nothing to do."
		end if
		return report
	end tell
end run

on splitString(theString, theDelimiter)
	set oldDelimiters to AppleScript's text item delimiters
	set AppleScript's text item delimiters to theDelimiter
	set theItems to text items of theString
	set AppleScript's text item delimiters to oldDelimiters
	return theItems
end splitString
