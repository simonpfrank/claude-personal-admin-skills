-- move-email.applescript
-- Moves a specific email to a mailbox, using sender+subject for fast lookup and Message-ID for precision
-- Usage: osascript move-email.applescript "message-id" "sender fragment" "subject fragment" "Filing/Purchases" "account-name"
-- Account name must be passed — use the Account field from scan-emails output.
-- Message-ID can be empty ("") — will fall back to sender+subject match if exactly one result.

on run argv
  if (count of argv) < 5 then
    return "ERROR: Usage: move-email.applescript <message-id> <sender> <subject> <mailbox> <account>"
  end if

  set msgID to item 1 of argv
  set senderMatch to item 2 of argv
  set subjectMatch to item 3 of argv
  set targetBox to item 4 of argv
  set accountName to item 5 of argv

  do shell script "mkdir -p /tmp/admin-skills && echo '[move-email] START account=" & accountName & " target=" & targetBox & "' > /tmp/admin-skills/move-email.log"

  with timeout of 30 seconds
    tell application "Mail"
      set theFolder to missing value
      try
        set theFolder to mailbox targetBox of account accountName
      end try
      if theFolder is missing value then
        do shell script "echo '[move-email] ERROR: target mailbox not found' >> /tmp/admin-skills/move-email.log"
        return "ERROR: Target mailbox not found: " & targetBox & " in account: " & accountName
      end if
      do shell script "echo '[move-email] TARGET_FOUND' >> /tmp/admin-skills/move-email.log"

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
        do shell script "echo '[move-email] ERROR: inbox not found' >> /tmp/admin-skills/move-email.log"
        return "ERROR: Could not find inbox for account: " & accountName
      end if

      do shell script "echo '[move-email] QUERY_SENT' >> /tmp/admin-skills/move-email.log"
      set msgs to (messages of acctInbox whose sender contains senderMatch and subject contains subjectMatch)
      set msgCount to count of msgs
      do shell script "echo '[move-email] sender+subject matches: " & msgCount & "' >> /tmp/admin-skills/move-email.log"

      if msgCount is 0 then
        do shell script "echo '[move-email] NOT_FOUND — no sender+subject match' >> /tmp/admin-skills/move-email.log"
        return "ERROR: No email found matching sender '" & senderMatch & "' + subject '" & subjectMatch & "' in account: " & accountName
      end if

      -- If exactly 1 sender+subject match, use it directly (no ID needed)
      if msgCount is 1 then
        set msg to item 1 of msgs
        do shell script "echo '[move-email] FOUND — single match, moving' >> /tmp/admin-skills/move-email.log"
        move msg to theFolder
        do shell script "echo '[move-email] MOVED' >> /tmp/admin-skills/move-email.log"
        return "Moved to " & targetBox
      end if

      -- Multiple matches — need Message-ID to disambiguate
      if msgID is "" then
        do shell script "echo '[move-email] ERROR: " & msgCount & " matches but no Message-ID to disambiguate' >> /tmp/admin-skills/move-email.log"
        return "ERROR: " & msgCount & " emails match sender+subject but no Message-ID was provided to disambiguate"
      end if

      -- Try contains match (handles truncation, angle brackets, encoding differences)
      repeat with msg in msgs
        set actualID to message id of msg
        if actualID contains msgID or msgID contains actualID then
          do shell script "echo '[move-email] FOUND — ID match, moving' >> /tmp/admin-skills/move-email.log"
          move msg to theFolder
          do shell script "echo '[move-email] MOVED' >> /tmp/admin-skills/move-email.log"
          return "Moved to " & targetBox
        end if
      end repeat

      -- Log the actual IDs for debugging
      set firstMsg to item 1 of msgs
      set firstID to message id of firstMsg
      do shell script "echo '[move-email] NOT_FOUND — ID mismatch. Passed: " & msgID & "' >> /tmp/admin-skills/move-email.log"
      do shell script "echo '[move-email] First match actual ID: " & firstID & "' >> /tmp/admin-skills/move-email.log"
      return "ERROR: " & msgCount & " emails match sender+subject but none match Message-ID. Check /tmp/admin-skills/move-email.log for ID comparison."
    end tell
  end timeout
end run
