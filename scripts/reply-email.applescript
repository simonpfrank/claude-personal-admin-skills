-- reply-email.applescript
-- Replies to an email matched by Message-ID, or by sender + subject fragment
-- Body is read from /tmp/admin-skills/reply-body.txt to avoid shell escaping issues
-- with newlines, apostrophes, quotes, etc.
--
-- Usage: Write body to /tmp/admin-skills/reply-body.txt first, then:
--   osascript reply-email.applescript "message-id" "" ""
--   osascript reply-email.applescript "" "sender@example.com" "subject fragment"
--   osascript reply-email.applescript "" "sender@example.com" "subject fragment" "Inbox/Filing/Processed" "Exchange"
-- Optional args 4-5: mailbox and account — for sender+subject fallback on filed emails.

on run argv
  if (count of argv) < 3 then
    return "ERROR: Usage: reply-email.applescript <message-id> <sender> <subject> [mailbox] [account]"
  end if

  set messageId to item 1 of argv
  set senderMatch to item 2 of argv
  set subjectMatch to item 3 of argv

  set targetMailbox to ""
  set targetAccount to ""
  if (count of argv) >= 5 then
    set targetMailbox to item 4 of argv
    set targetAccount to item 5 of argv
  end if

  do shell script "mkdir -p /tmp/admin-skills && echo '[reply-email] START' > /tmp/admin-skills/reply-email.log"

  -- Read reply body from temp file
  set bodyFile to "/tmp/admin-skills/reply-body.txt"
  try
    set replyBody to do shell script "cat " & quoted form of bodyFile
  on error
    do shell script "echo '[reply-email] ERROR: body file not found' >> /tmp/admin-skills/reply-email.log"
    return "ERROR: Reply body file not found at " & bodyFile & ". Write the body there first."
  end try

  if replyBody is "" then
    return "ERROR: Reply body file is empty"
  end if

  with timeout of 30 seconds
    tell application "Mail"
      set foundMsg to missing value

      -- Search all mailboxes for Message-ID match
      if messageId is not "" then
        set allAccounts to every account
        repeat with acct in allAccounts
          set acctName to name of acct
          do shell script "echo '[reply-email] searching: " & acctName & "' >> /tmp/admin-skills/reply-email.log"
          set allBoxes to every mailbox of acct
          repeat with mbox in allBoxes
            try
              set candidates to (messages of mbox whose message id = messageId)
              if (count of candidates) > 0 then
                set foundMsg to item 1 of candidates
                do shell script "echo '[reply-email] FOUND in " & acctName & "/" & (name of mbox) & "' >> /tmp/admin-skills/reply-email.log"
                exit repeat
              end if
            end try
          end repeat
          if foundMsg is not missing value then exit repeat
        end repeat
      end if

      -- Fallback: search by sender + subject
      if foundMsg is missing value and senderMatch is not "" and subjectMatch is not "" then
        if targetMailbox is not "" and targetAccount is not "" then
          -- Search a specific mailbox
          do shell script "echo '[reply-email] fallback search in " & targetAccount & "/" & targetMailbox & "' >> /tmp/admin-skills/reply-email.log"
          try
            set mbox to mailbox targetMailbox of account targetAccount
            set candidates to (messages of mbox whose sender contains senderMatch and subject contains subjectMatch)
            if (count of candidates) > 0 then
              set foundMsg to item 1 of candidates
              do shell script "echo '[reply-email] FOUND in " & targetAccount & "/" & targetMailbox & "' >> /tmp/admin-skills/reply-email.log"
            end if
          end try
        else
          -- Search per-account inboxes
          do shell script "echo '[reply-email] fallback search by sender+subject' >> /tmp/admin-skills/reply-email.log"
          repeat with acct in every account
            try
              set acctInbox to missing value
              try
                set acctInbox to mailbox "INBOX" of acct
              end try
              if acctInbox is missing value then set acctInbox to mailbox "Inbox" of acct
              set candidates to (messages of acctInbox whose sender contains senderMatch and subject contains subjectMatch)
              if (count of candidates) > 0 then
                set foundMsg to item 1 of candidates
                do shell script "echo '[reply-email] FOUND in " & (name of acct) & "/Inbox' >> /tmp/admin-skills/reply-email.log"
                exit repeat
              end if
            end try
          end repeat
        end if
      end if

      if foundMsg is missing value then
        do shell script "echo '[reply-email] NOT_FOUND' >> /tmp/admin-skills/reply-email.log"
        return "ERROR: No matching email found"
      end if

      set replyMsg to reply foundMsg opening window no
      set content of replyMsg to replyBody
      send replyMsg
      do shell script "echo '[reply-email] SENT' >> /tmp/admin-skills/reply-email.log"
    end tell
  end timeout

  return "Reply sent"
end run
