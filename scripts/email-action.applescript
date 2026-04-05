-- email-action.applescript
-- Unified email action script: move, delete, reply, save-attachment
-- One find algorithm, one file. Replaces move-email, delete-email, reply-email, save-attachment.
--
-- Usage:
--   osascript email-action.applescript <action> <msgID> <sender> <subject> <account> <sourceMailbox> [action args...]
--
-- Common args (positions 1-6):
--   action       — move | delete | reply | save-attachment
--   msgID        — Message-ID from scan output ("" if unavailable)
--   senderMatch  — sender name or email fragment
--   subjectMatch — subject fragment
--   accountName  — account name from scan output (required — never searches all accounts)
--   sourceMailbox — mailbox to search ("" = inbox)
--
-- Action-specific args (position 7+):
--   move:            arg 7 = targetMailbox (e.g. "Inbox/Filing/Purchases")
--   delete:          (none)
--   reply:           (none — body read from /tmp/admin-skills/reply-body.txt)
--   save-attachment: arg 7 = destFolder, arg 8 = filterMode ("docs" default, "pdf", "all")

property foundMsg : missing value
property findError : ""
property logFile : "/tmp/admin-skills/email-action.log"

-- ============================================================
-- HANDLERS
-- ============================================================

on logMsg(msg)
	do shell script "echo '[email-action] " & msg & "' >> " & quoted form of my logFile
end logMsg

on getInbox(acct)
	tell application "Mail"
		set inboxRef to missing value
		try
			set inboxRef to mailbox "INBOX" of acct
		end try
		if inboxRef is missing value then
			try
				set inboxRef to mailbox "Inbox" of acct
			end try
		end if
		return inboxRef
	end tell
end getInbox

on findInMailbox(mbox, senderMatch, subjectMatch, msgID)
	-- Searches a single mailbox. Sets foundMsg or returns false.
	tell application "Mail"
		set msgs to (messages of mbox whose sender contains senderMatch and subject contains subjectMatch)
		set msgCount to count of msgs

		if msgCount is 0 then
			return false
		end if

		if msgCount is 1 then
			set my foundMsg to item 1 of msgs
			my logMsg("FOUND — single match in " & (name of mbox))
			return true
		end if

		-- Multiple matches — need Message-ID to disambiguate
		if msgID is "" then
			set my findError to msgCount & " emails match sender+subject but no Message-ID to disambiguate"
			my logMsg("AMBIGUOUS — " & msgCount & " matches, no ID")
			return false
		end if

		repeat with m in msgs
			set actualID to message id of m
			if actualID contains msgID or msgID contains actualID then
				set my foundMsg to m
				my logMsg("FOUND — ID match in " & (name of mbox))
				return true
			end if
		end repeat

		-- ID provided but didn't match any of the candidates
		set firstID to message id of item 1 of msgs
		my logMsg("ID_MISMATCH — " & msgCount & " sender+subject matches, none matched ID. First actual: " & firstID)
		set my findError to msgCount & " emails match sender+subject but none match Message-ID. Check " & my logFile
		return false
	end tell
end findInMailbox

on findEmail(msgID, senderMatch, subjectMatch, accountName, sourceMailbox)
	set my foundMsg to missing value
	set my findError to ""

	tell application "Mail"
		set acct to missing value
		try
			set acct to account accountName
		on error
			set my findError to "Account not found: " & accountName
			my logMsg("ERROR: " & my findError)
			return
		end try

		-- PHASE 1: Search sourceMailbox (or inbox)
		set searchBox to missing value
		if sourceMailbox is "" then
			set searchBox to my getInbox(acct)
			if searchBox is missing value then
				set my findError to "Could not find inbox for account: " & accountName
				my logMsg("ERROR: " & my findError)
				return
			end if
			my logMsg("Phase 1: searching inbox")
		else
			try
				set searchBox to mailbox sourceMailbox of acct
			on error
				set my findError to "Mailbox not found: " & sourceMailbox & " in account: " & accountName
				my logMsg("ERROR: " & my findError)
				return
			end try
			my logMsg("Phase 1: searching " & sourceMailbox)
		end if

		set phase1Result to my findInMailbox(searchBox, senderMatch, subjectMatch, msgID)
		if my foundMsg is not missing value then return

		-- PHASE 2: Try the other location (inbox ↔ sourceMailbox)
		if sourceMailbox is not "" then
			my logMsg("Phase 2: searching inbox (fallback)")
			set inboxBox to my getInbox(acct)
			if inboxBox is not missing value then
				set my findError to ""
				set phase2Result to my findInMailbox(inboxBox, senderMatch, subjectMatch, msgID)
				if my foundMsg is not missing value then return
			end if
		end if

		-- PHASE 3: Last resort — search all mailboxes of this account with per-mailbox timeout
		-- Only if Phase 1 found zero sender+subject matches (not ambiguous matches)
		if my findError does not contain "disambiguate" and my findError does not contain "Message-ID" then
			my logMsg("Phase 3: searching all mailboxes of " & accountName)
			set allBoxes to every mailbox of acct
			repeat with mbox in allBoxes
				try
					with timeout of 5 seconds
						set candidates to (messages of mbox whose sender contains senderMatch and subject contains subjectMatch)
						if (count of candidates) > 0 then
							if msgID is not "" then
								repeat with m in candidates
									set actualID to message id of m
									if actualID contains msgID or msgID contains actualID then
										set my foundMsg to m
										my logMsg("FOUND in " & (name of mbox) & " — ID match (Phase 3)")
										return
									end if
								end repeat
							else if (count of candidates) is 1 then
								set my foundMsg to item 1 of candidates
								my logMsg("FOUND in " & (name of mbox) & " — single match (Phase 3)")
								return
							end if
						end if
					end timeout
				on error
					my logMsg("TIMEOUT searching " & (name of mbox) & " — skipped")
				end try
			end repeat
			set my findError to "No matching email found in account " & accountName
			my logMsg("NOT_FOUND after all phases")
		end if
	end tell
end findEmail

-- ============================================================
-- ACTION HANDLERS
-- ============================================================

on doMove(msg, targetMailbox, accountName)
	tell application "Mail"
		set theFolder to missing value
		try
			set theFolder to mailbox targetMailbox of account accountName
		end try
		if theFolder is missing value then
			return "ERROR: Target mailbox not found: " & targetMailbox & " in account: " & accountName
		end if
		move msg to theFolder
		my logMsg("MOVED to " & targetMailbox)
		return "Moved to " & targetMailbox
	end tell
end doMove

on doDelete(msg)
	tell application "Mail"
		delete msg
		my logMsg("DELETED")
		return "Deleted"
	end tell
end doDelete

on doReply(msg)
	set bodyFile to "/tmp/admin-skills/reply-body.txt"
	try
		set replyBody to do shell script "cat " & quoted form of bodyFile
	on error
		return "ERROR: Reply body file not found at " & bodyFile & ". Write the body there first."
	end try
	if replyBody is "" then
		return "ERROR: Reply body file is empty"
	end if

	tell application "Mail"
		set replyMsg to reply msg opening window no
		set content of replyMsg to replyBody
		send replyMsg
		my logMsg("REPLY SENT")
	end tell
	return "Reply sent"
end doReply

on doSaveAttachment(msg, destFolder, filterMode)
	do shell script "mkdir -p " & quoted form of destFolder

	tell application "Mail"
		set atts to mail attachments of msg
		if (count of atts) = 0 then
			my logMsg("NO_ATTACHMENTS")
			return "No attachments found"
		end if

		set savedFiles to {}
		set skippedFiles to {}
		repeat with att in atts
			set attName to name of att
			set lowerName to do shell script "echo " & quoted form of attName & " | tr '[:upper:]' '[:lower:]'"

			set shouldSave to false
			if filterMode is "all" then
				set shouldSave to true
			else if filterMode is "pdf" then
				if lowerName ends with ".pdf" then set shouldSave to true
			else
				-- "docs" mode: save everything except inline images
				if lowerName ends with ".png" or lowerName ends with ".jpg" or lowerName ends with ".jpeg" or lowerName ends with ".gif" or lowerName ends with ".bmp" then
					set shouldSave to false
				else
					set shouldSave to true
				end if
			end if

			if shouldSave then
				set attPath to destFolder & "/" & attName
				save att in POSIX file attPath
				my logMsg("SAVED: " & attName)
				set end of savedFiles to attName
			else
				my logMsg("SKIPPED: " & attName)
				set end of skippedFiles to attName
			end if
		end repeat

		if (count of savedFiles) = 0 then
			return "No matching attachments (skipped " & (count of skippedFiles) & " image files)"
		end if

		set output to "Saved: " & (savedFiles as text)
		if (count of skippedFiles) > 0 then
			set output to output & " (skipped " & (count of skippedFiles) & " images)"
		end if
		return output
	end tell
end doSaveAttachment

-- ============================================================
-- MAIN
-- ============================================================

on run argv
	if (count of argv) < 6 then
		return "ERROR: Usage: email-action.applescript <action> <msgID> <sender> <subject> <account> <sourceMailbox> [action args...]"
	end if

	set action to item 1 of argv
	set msgID to item 2 of argv
	set senderMatch to item 3 of argv
	set subjectMatch to item 4 of argv
	set accountName to item 5 of argv
	set sourceMailbox to item 6 of argv

	-- Validate action
	if action is not "move" and action is not "delete" and action is not "reply" and action is not "save-attachment" then
		return "ERROR: Unknown action '" & action & "'. Must be: move, delete, reply, save-attachment"
	end if

	-- Validate action-specific args
	if action is "move" and (count of argv) < 7 then
		return "ERROR: move requires arg 7: targetMailbox"
	end if
	if action is "save-attachment" and (count of argv) < 7 then
		return "ERROR: save-attachment requires arg 7: destFolder"
	end if

	do shell script "mkdir -p /tmp/admin-skills && echo '[email-action] START action=" & action & " account=" & accountName & "' > " & quoted form of logFile

	-- Find the email
	with timeout of 60 seconds
		findEmail(msgID, senderMatch, subjectMatch, accountName, sourceMailbox)
	end timeout

	if foundMsg is missing value then
		return "ERROR: " & findError
	end if

	-- Execute the action
	if action is "move" then
		set targetMailbox to item 7 of argv
		return doMove(foundMsg, targetMailbox, accountName)
	else if action is "delete" then
		return doDelete(foundMsg)
	else if action is "reply" then
		return doReply(foundMsg)
	else if action is "save-attachment" then
		set destFolder to item 7 of argv
		set filterMode to "docs"
		if (count of argv) ≥ 8 then
			set filterMode to item 8 of argv
		end if
		return doSaveAttachment(foundMsg, destFolder, filterMode)
	end if
end run
