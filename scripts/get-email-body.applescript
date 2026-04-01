-- get-email-body.applescript
-- Fetches body of a single email using the same per-account INBOX + date filter as scan-emails
-- Usage:
--   Inbox search:    osascript get-email-body.applescript "subject fragment" seconds_ago
--   Specific mailbox: osascript get-email-body.applescript "subject fragment" seconds_ago "Inbox/Filing/Processed" "Exchange"
-- seconds_ago: how old the email is (from scan output date). Creates a 24-hour window to search.
-- Optional args 3-4: mailbox and account — if provided, searches that mailbox only (no date filter needed).

on run argv
  if (count of argv) < 2 then
    return "Usage: get-email-body.applescript <subject_fragment> <seconds_ago> [mailbox] [account]"
  end if

  set subjectMatch to item 1 of argv
  set secondsAgo to (item 2 of argv) as number

  set targetMailbox to ""
  set targetAccount to ""
  if (count of argv) >= 4 then
    set targetMailbox to item 3 of argv
    set targetAccount to item 4 of argv
  end if

  do shell script "mkdir -p /tmp/admin-skills && echo '[get-email-body] START subject=" & subjectMatch & "' > /tmp/admin-skills/get-email-body.log"

  with timeout of 60 seconds
    tell application "Mail"

      if targetMailbox is not "" and targetAccount is not "" then
        -- Search a specific mailbox (no date filter — search all messages by subject)
        do shell script "echo '[get-email-body] searching: " & targetAccount & "/" & targetMailbox & "' >> /tmp/admin-skills/get-email-body.log"
        try
          set mbox to mailbox targetMailbox of account targetAccount
          set matched to (messages of mbox whose subject contains subjectMatch)
          if (count of matched) > 0 then
            set msg to item 1 of matched
            do shell script "echo '[get-email-body] FOUND' >> /tmp/admin-skills/get-email-body.log"
            set msgBody to content of msg
            if (length of msgBody) > 1500 then
              set msgBody to (text 1 thru 1500 of msgBody) & "..."
            end if
            return msgBody
          end if
        on error errMsg
          do shell script "echo '[get-email-body] ERROR: " & errMsg & "' >> /tmp/admin-skills/get-email-body.log"
          return "ERROR: Could not search mailbox '" & targetMailbox & "' in account '" & targetAccount & "': " & errMsg
        end try
      else
        -- Default: search per-account inboxes with date window
        set windowStart to (current date) - secondsAgo - 43200
        set windowEnd to (current date) - secondsAgo + 43200

        repeat with acct in every account
          try
            set acctInbox to missing value
            try
              set acctInbox to mailbox "INBOX" of acct
            end try
            if acctInbox is missing value then set acctInbox to mailbox "Inbox" of acct

            set windowMsgs to (messages of acctInbox whose date received >= windowStart and date received <= windowEnd)
            repeat with msg in windowMsgs
              if (subject of msg) contains subjectMatch then
                do shell script "echo '[get-email-body] FOUND' >> /tmp/admin-skills/get-email-body.log"
                set msgBody to content of msg
                if (length of msgBody) > 1500 then
                  set msgBody to (text 1 thru 1500 of msgBody) & "..."
                end if
                return msgBody
              end if
            end repeat
          end try
        end repeat
      end if
    end tell
  end timeout

  do shell script "echo '[get-email-body] NOT_FOUND' >> /tmp/admin-skills/get-email-body.log"
  return "Email not found"
end run
