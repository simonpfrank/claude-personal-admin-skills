-- scan-emails.applescript
-- Returns emails received in the last N seconds, including message ID
-- Usage: osascript scan-emails.applescript 14400   (last 4 hours)
-- Default: last 86400 seconds (24 hours)

on run argv
  set secondsAgo to 86400
  if (count of argv) >= 1 then
    set secondsAgo to (item 1 of argv) as number
  end if

  set cutoffDate to (current date) - secondsAgo

  do shell script "mkdir -p /tmp/admin-skills && echo '[scan-emails] START' > /tmp/admin-skills/scan-emails.log"

  try
    with timeout of 120 seconds
      tell application "Mail"
        do shell script "echo '[scan-emails] MAIL_CONNECTED' >> /tmp/admin-skills/scan-emails.log"

      set output to ""
      set matchCount to 0
      set msgLimit to 75

      -- Search per-account INBOX (much faster than unified inbox on large mailboxes)
      repeat with acct in every account
        set acctName to name of acct
        do shell script "echo '[scan-emails] account-start: " & acctName & "' >> /tmp/admin-skills/scan-emails.log"

        try
          with timeout of 45 seconds
            set acctInbox to missing value
            try
              set acctInbox to mailbox "INBOX" of acct
            end try
            if acctInbox is missing value then set acctInbox to mailbox "Inbox" of acct
            set recentMsgs to (messages of acctInbox whose date received >= cutoffDate)
            repeat with msg in recentMsgs
              if matchCount >= msgLimit then
                set output to output & "[Scan capped at " & msgLimit & " emails.]" & linefeed
                exit repeat
              end if
              set output to output & "From:       " & (sender of msg) & linefeed
              set output to output & "Date:       " & ((date received of msg) as string) & linefeed
              set output to output & "Subject:    " & (subject of msg) & linefeed
              set output to output & "Message-ID: " & (message id of msg) & linefeed
              set output to output & "Account:    " & acctName & linefeed
              set output to output & "---" & linefeed
              set matchCount to matchCount + 1
            end repeat
            do shell script "echo '[scan-emails] account-done: " & acctName & "' >> /tmp/admin-skills/scan-emails.log"
          end timeout
        on error errMsg
          do shell script "echo '[scan-emails] account-FAILED: " & acctName & " — " & errMsg & "' >> /tmp/admin-skills/scan-emails.log"
          set output to output & "[Account " & acctName & " timed out — skipped]" & linefeed
        end try

        if matchCount >= msgLimit then exit repeat
      end repeat

      do shell script "echo '[scan-emails] DONE — " & matchCount & " emails' >> /tmp/admin-skills/scan-emails.log"

      if output is "" then
        return "No new emails since " & (cutoffDate as string)
      end if

      return "Found " & matchCount & " email(s):" & linefeed & linefeed & output
    end tell
  end timeout
  on error errMsg number errNum
    do shell script "echo '[scan-emails] ERROR: " & errMsg & "' >> /tmp/admin-skills/scan-emails.log"
    if errNum is -1712 then
      return "ERROR: Mail.app is not responding (timed out). Check that Mail.app is open and not syncing. Log: /tmp/admin-skills/scan-emails.log"
    end if
    return "ERROR: " & errMsg & " (code " & errNum & "). Log: /tmp/admin-skills/scan-emails.log"
  end try
end run
