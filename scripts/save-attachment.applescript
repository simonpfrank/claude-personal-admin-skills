-- save-attachment.applescript
-- Saves attachments from a specific email, using sender+subject for fast lookup and Message-ID for precision
-- Usage:
--   osascript save-attachment.applescript "message-id" "sender" "subject" "/path/to/folder" "account-name"
--   osascript save-attachment.applescript "message-id" "sender" "subject" "/path/to/folder" "account-name" "pdf"
--   osascript save-attachment.applescript "message-id" "sender" "subject" "/path/to/folder" "account-name" "all"
--   osascript save-attachment.applescript "message-id" "sender" "subject" "/path/to/folder" "account-name" "all" "Inbox/Filing/Processed"
-- Account name must be passed — use the Account field from scan-emails output.
-- Message-ID can be empty ("") — will fall back to sender+subject match if exactly one result.
-- Optional 7th arg: mailbox path to search instead of inbox (for filed emails).

on run argv
  if (count of argv) < 5 then
    return "ERROR: Usage: save-attachment.applescript <message-id> <sender> <subject> <folder_path> <account> [filter]"
  end if

  set msgID to item 1 of argv
  set senderMatch to item 2 of argv
  set subjectMatch to item 3 of argv
  set destFolder to item 4 of argv
  set accountName to item 5 of argv

  set filterMode to "docs"
  if (count of argv) ≥ 6 then
    set filterMode to item 6 of argv
  end if

  set targetMailbox to ""
  if (count of argv) ≥ 7 then
    set targetMailbox to item 7 of argv
  end if

  do shell script "mkdir -p /tmp/admin-skills && echo '[save-attachment] START account=" & accountName & "' > /tmp/admin-skills/save-attachment.log"
  do shell script "mkdir -p " & quoted form of destFolder

  with timeout of 30 seconds
    tell application "Mail"
      set searchBox to missing value

      if targetMailbox is not "" then
        -- Search a specific mailbox (for filed emails)
        try
          set searchBox to mailbox targetMailbox of account accountName
          do shell script "echo '[save-attachment] using mailbox: " & targetMailbox & "' >> /tmp/admin-skills/save-attachment.log"
        on error
          do shell script "echo '[save-attachment] ERROR: mailbox not found: " & targetMailbox & "' >> /tmp/admin-skills/save-attachment.log"
          return "ERROR: Mailbox not found: " & targetMailbox & " in account: " & accountName
        end try
      else
        -- Default: search inbox (try both name variants)
        try
          set searchBox to mailbox "INBOX" of account accountName
        end try
        if searchBox is missing value then
          try
            set searchBox to mailbox "Inbox" of account accountName
          end try
        end if
        if searchBox is missing value then
          do shell script "echo '[save-attachment] ERROR: inbox not found' >> /tmp/admin-skills/save-attachment.log"
          return "ERROR: Could not find inbox for account: " & accountName
        end if
      end if

      do shell script "echo '[save-attachment] QUERY_SENT' >> /tmp/admin-skills/save-attachment.log"
      set msgs to (messages of searchBox whose sender contains senderMatch and subject contains subjectMatch)
      set msgCount to count of msgs
      do shell script "echo '[save-attachment] sender+subject matches: " & msgCount & "' >> /tmp/admin-skills/save-attachment.log"

      if msgCount is 0 then
        do shell script "echo '[save-attachment] NOT_FOUND — no sender+subject match' >> /tmp/admin-skills/save-attachment.log"
        return "ERROR: No email found matching sender '" & senderMatch & "' + subject '" & subjectMatch & "' in account: " & accountName
      end if

      set msg to missing value

      -- If exactly 1 sender+subject match, use it directly (no ID needed)
      if msgCount is 1 then
        set msg to item 1 of msgs
        do shell script "echo '[save-attachment] FOUND — single match' >> /tmp/admin-skills/save-attachment.log"
      else if msgID is "" then
        do shell script "echo '[save-attachment] ERROR: " & msgCount & " matches but no Message-ID to disambiguate' >> /tmp/admin-skills/save-attachment.log"
        return "ERROR: " & msgCount & " emails match sender+subject but no Message-ID was provided to disambiguate"
      else
        -- Multiple matches — use contains for ID matching
        repeat with m in msgs
          set actualID to message id of m
          if actualID contains msgID or msgID contains actualID then
            set msg to m
            do shell script "echo '[save-attachment] FOUND — ID match' >> /tmp/admin-skills/save-attachment.log"
            exit repeat
          end if
        end repeat
        if msg is missing value then
          set firstMsg to item 1 of msgs
          set firstID to message id of firstMsg
          do shell script "echo '[save-attachment] NOT_FOUND — ID mismatch. Passed: " & msgID & "' >> /tmp/admin-skills/save-attachment.log"
          do shell script "echo '[save-attachment] First match actual ID: " & firstID & "' >> /tmp/admin-skills/save-attachment.log"
          return "ERROR: " & msgCount & " emails match sender+subject but none match Message-ID. Check /tmp/admin-skills/save-attachment.log for ID comparison."
        end if
      end if

      do shell script "echo '[save-attachment] checking attachments' >> /tmp/admin-skills/save-attachment.log"
      set atts to mail attachments of msg
      if (count of atts) = 0 then
        do shell script "echo '[save-attachment] NO_ATTACHMENTS' >> /tmp/admin-skills/save-attachment.log"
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
          if lowerName ends with ".png" or lowerName ends with ".jpg" or lowerName ends with ".jpeg" or lowerName ends with ".gif" or lowerName ends with ".bmp" then
            set shouldSave to false
          else
            set shouldSave to true
          end if
        end if

        if shouldSave then
          set attPath to destFolder & "/" & attName
          save att in POSIX file attPath
          do shell script "echo '[save-attachment] SAVED: " & attName & "' >> /tmp/admin-skills/save-attachment.log"
          set end of savedFiles to attName
        else
          do shell script "echo '[save-attachment] SKIPPED: " & attName & "' >> /tmp/admin-skills/save-attachment.log"
          set end of skippedFiles to attName
        end if
      end repeat

      do shell script "echo '[save-attachment] DONE' >> /tmp/admin-skills/save-attachment.log"

      if (count of savedFiles) = 0 then
        return "No matching attachments (skipped " & (count of skippedFiles) & " image files)"
      end if

      set output to "Saved: " & (savedFiles as text)
      if (count of skippedFiles) > 0 then
        set output to output & " (skipped " & (count of skippedFiles) & " images)"
      end if
      return output
    end tell
  end timeout
end run
