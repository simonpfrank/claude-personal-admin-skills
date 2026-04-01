-- delete-email.applescript
-- Deletes a specific email, using sender+subject for fast lookup and Message-ID for precision
-- Usage: osascript delete-email.applescript "message-id" "sender fragment" "subject fragment" "account-name"
-- Account name must be passed — use the Account field from scan-emails output.
-- Message-ID can be empty ("") — will fall back to sender+subject match if exactly one result.

on run argv
  if (count of argv) < 4 then
    return "ERROR: Usage: delete-email.applescript <message-id> <sender> <subject> <account>"
  end if

  set msgID to item 1 of argv
  set senderMatch to item 2 of argv
  set subjectMatch to item 3 of argv
  set accountName to item 4 of argv

  do shell script "mkdir -p /tmp/admin-skills && echo '[delete-email] START account=" & accountName & "' > /tmp/admin-skills/delete-email.log"

  with timeout of 30 seconds
    tell application "Mail"
      -- Try both inbox name variants (Gmail uses INBOX, Exchange/iCloud use Inbox)
      set acctInbox to missing value
      try
        set acctInbox to mailbox "INBOX" of account accountName
      end try
      if acctInbox is missing value then
        try
          set acctInbox to mailbox "Inbox" of account accountName
        end try
      end if
      if acctInbox is missing value then
        do shell script "echo '[delete-email] ERROR: inbox not found' >> /tmp/admin-skills/delete-email.log"
        return "ERROR: Could not find inbox for account: " & accountName
      end if

      do shell script "echo '[delete-email] QUERY_SENT' >> /tmp/admin-skills/delete-email.log"
      set msgs to (messages of acctInbox whose sender contains senderMatch and subject contains subjectMatch)
      set msgCount to count of msgs
      do shell script "echo '[delete-email] sender+subject matches: " & msgCount & "' >> /tmp/admin-skills/delete-email.log"

      if msgCount is 0 then
        do shell script "echo '[delete-email] NOT_FOUND — no sender+subject match' >> /tmp/admin-skills/delete-email.log"
        return "ERROR: No email found matching sender '" & senderMatch & "' + subject '" & subjectMatch & "' in account: " & accountName
      end if

      -- If exactly 1 sender+subject match, use it directly (no ID needed)
      if msgCount is 1 then
        set msg to item 1 of msgs
        do shell script "echo '[delete-email] FOUND — single match, deleting' >> /tmp/admin-skills/delete-email.log"
        delete msg
        do shell script "echo '[delete-email] DELETED' >> /tmp/admin-skills/delete-email.log"
        return "Deleted"
      end if

      -- Multiple matches — need Message-ID to disambiguate
      if msgID is "" then
        do shell script "echo '[delete-email] ERROR: " & msgCount & " matches but no Message-ID to disambiguate' >> /tmp/admin-skills/delete-email.log"
        return "ERROR: " & msgCount & " emails match sender+subject but no Message-ID was provided to disambiguate"
      end if

      -- Try contains match (handles truncation, angle brackets, encoding differences)
      repeat with msg in msgs
        set actualID to message id of msg
        if actualID contains msgID or msgID contains actualID then
          do shell script "echo '[delete-email] FOUND — ID match, deleting' >> /tmp/admin-skills/delete-email.log"
          delete msg
          do shell script "echo '[delete-email] DELETED' >> /tmp/admin-skills/delete-email.log"
          return "Deleted"
        end if
      end repeat

      -- Log the actual IDs for debugging
      set firstMsg to item 1 of msgs
      set firstID to message id of firstMsg
      do shell script "echo '[delete-email] NOT_FOUND — ID mismatch. Passed: " & msgID & "' >> /tmp/admin-skills/delete-email.log"
      do shell script "echo '[delete-email] First match actual ID: " & firstID & "' >> /tmp/admin-skills/delete-email.log"
      return "ERROR: " & msgCount & " emails match sender+subject but none match Message-ID. Check /tmp/admin-skills/delete-email.log for ID comparison."
    end tell
  end timeout
end run
