-- search-email.applescript
-- Searches Mail for messages from a sender (by email or name fragment)
-- Usage:
--   Inboxes:          osascript search-email.applescript "search term" [count]
--   Specific mailbox:  osascript search-email.applescript "search term" 3 "Inbox/Filing/Processed" "Exchange"
-- If mailbox and account are provided, searches that mailbox only. Otherwise searches all inboxes.

on run argv
  if (count of argv) is 0 then
    return "Usage: search-email.applescript <sender> [count] [mailbox] [account]"
  end if

  set searchTerm to item 1 of argv
  set maxResults to 3
  if (count of argv) >= 2 then
    set maxResults to (item 2 of argv) as integer
  end if

  set targetMailbox to ""
  set targetAccount to ""
  if (count of argv) >= 4 then
    set targetMailbox to item 3 of argv
    set targetAccount to item 4 of argv
  end if

  do shell script "mkdir -p /tmp/admin-skills && echo '[search-email] START term=" & searchTerm & "' > /tmp/admin-skills/search-email.log"

  with timeout of 30 seconds
    tell application "Mail"
      set allMatched to {}
      set allAcctNames to {}

      if targetMailbox is not "" and targetAccount is not "" then
        -- Search a specific mailbox in a specific account
        do shell script "echo '[search-email] searching: " & targetAccount & "/" & targetMailbox & "' >> /tmp/admin-skills/search-email.log"
        try
          set mbox to mailbox targetMailbox of account targetAccount
          set matched to (messages of mbox whose sender contains searchTerm)
          repeat with msg in matched
            set end of allMatched to msg
            set end of allAcctNames to targetAccount
          end repeat
        on error errMsg
          do shell script "echo '[search-email] ERROR: " & errMsg & "' >> /tmp/admin-skills/search-email.log"
          return "ERROR: Could not search mailbox '" & targetMailbox & "' in account '" & targetAccount & "': " & errMsg
        end try
      else
        -- Search per-account inboxes (default)
        repeat with acct in every account
          set acctName to name of acct
          try
            set acctInbox to missing value
            try
              set acctInbox to mailbox "INBOX" of acct
            end try
            if acctInbox is missing value then set acctInbox to mailbox "Inbox" of acct

            do shell script "echo '[search-email] searching: " & acctName & "' >> /tmp/admin-skills/search-email.log"
            set matched to (messages of acctInbox whose sender contains searchTerm)
            repeat with msg in matched
              set end of allMatched to msg
              set end of allAcctNames to acctName
            end repeat
          end try
        end repeat
      end if

      set total to count of allMatched
      do shell script "echo '[search-email] DONE — " & total & " results' >> /tmp/admin-skills/search-email.log"

      if total is 0 then
        return "No emails found from: " & searchTerm
      end if

      set output to "Found " & total & " email(s) from " & searchTerm & ". Most recent:" & linefeed & linefeed

      if total < maxResults then set maxResults to total

      repeat with i from 1 to maxResults
        set msg to item i of allMatched
        set output to output & "Subject: " & (subject of msg) & linefeed
        set output to output & "Date:    " & ((date sent of msg) as string) & linefeed
        set output to output & "From:    " & (sender of msg) & linefeed
        set output to output & "Account: " & (item i of allAcctNames) & linefeed
        set output to output & "---" & linefeed
      end repeat

      return output
    end tell
  end timeout
end run
