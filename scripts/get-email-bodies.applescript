-- get-email-bodies.applescript
-- Fetches bodies for multiple emails in a single AppleScript call (faster than N separate calls)
-- Usage: osascript get-email-bodies.applescript "subject1|||seconds_ago1|||subject2|||seconds_ago2|||..."
-- Each pair is subject_fragment and seconds_ago, separated by |||
-- Returns bodies separated by ===EMAIL_SEPARATOR===

on run argv
  if (count of argv) < 1 then
    return "Usage: get-email-bodies.applescript \"subject1|||seconds1|||subject2|||seconds2\""
  end if

  set inputStr to item 1 of argv
  set AppleScript's text item delimiters to "|||"
  set parts to text items of inputStr
  set AppleScript's text item delimiters to ""

  set output to ""

  do shell script "mkdir -p /tmp/admin-skills && echo '[get-email-bodies] START' > /tmp/admin-skills/get-email-bodies.log"

  with timeout of 120 seconds
    tell application "Mail"
      -- Collect all account inboxes once
      set inboxes to {}
      repeat with acct in every account
        try
          set acctInbox to missing value
          try
            set acctInbox to mailbox "INBOX" of acct
          end try
          if acctInbox is missing value then set acctInbox to mailbox "Inbox" of acct
          set end of inboxes to acctInbox
        end try
      end repeat

      -- Process each subject/seconds pair
      set pairCount to ((count of parts) / 2) as integer
      repeat with i from 1 to pairCount
        set subjectMatch to item ((i - 1) * 2 + 1) of parts
        set secondsAgo to (item ((i - 1) * 2 + 2) of parts) as number

        set windowStart to (current date) - secondsAgo - 43200
        set windowEnd to (current date) - secondsAgo + 43200

        set foundBody to "Email not found"
        do shell script "echo '[get-email-bodies] searching: " & subjectMatch & "' >> /tmp/admin-skills/get-email-bodies.log"

        repeat with anInbox in inboxes
          try
            set windowMsgs to (messages of anInbox whose date received ≥ windowStart and date received ≤ windowEnd)
            repeat with msg in windowMsgs
              if (subject of msg) contains subjectMatch then
                set msgBody to content of msg
                if (length of msgBody) > 1500 then
                  set msgBody to (text 1 thru 1500 of msgBody) & "..."
                end if
                set foundBody to msgBody
                exit repeat
              end if
            end repeat
          end try
          if foundBody is not "Email not found" then exit repeat
        end repeat

        if i > 1 then set output to output & "===EMAIL_SEPARATOR===" & linefeed
        set output to output & "Subject: " & subjectMatch & linefeed & "Body:" & linefeed & foundBody & linefeed
      end repeat
    end tell
  end timeout

  do shell script "echo '[get-email-bodies] DONE' >> /tmp/admin-skills/get-email-bodies.log"
  return output
end run
