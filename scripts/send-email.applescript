-- send-email.applescript
-- Composes and sends a new email via Mail.app
-- Body is read from /tmp/admin-skills/email-body.txt to avoid shell escaping issues
-- with newlines, apostrophes, quotes, etc.
--
-- Usage: Write body to /tmp/admin-skills/email-body.txt first, then:
--   osascript send-email.applescript "to@example.com" "Subject" [account-name]
-- account-name: optional, matches account name in Mail.app. Defaults to first account.

on run argv
  if (count of argv) < 2 then
    return "ERROR: Usage: send-email.applescript <to> <subject> [account-name]"
  end if

  set toAddress to item 1 of argv
  set emailSubject to item 2 of argv
  set preferredAccount to ""
  if (count of argv) >= 3 then
    set preferredAccount to item 3 of argv
  end if

  do shell script "mkdir -p /tmp/admin-skills && echo '[send-email] START to=" & toAddress & "' > /tmp/admin-skills/send-email.log"

  -- Read body from temp file
  set bodyFile to "/tmp/admin-skills/email-body.txt"
  try
    set emailBody to do shell script "cat " & quoted form of bodyFile
  on error
    do shell script "echo '[send-email] ERROR: body file not found' >> /tmp/admin-skills/send-email.log"
    return "ERROR: Email body file not found at " & bodyFile & ". Write the body there first."
  end try

  if emailBody is "" then
    return "ERROR: Email body file is empty"
  end if

  with timeout of 30 seconds
    tell application "Mail"
      -- Find sender account: match by name if given, otherwise use first account
      set senderAddress to ""
      set fallbackAddress to ""
      repeat with acct in every account
        try
          set acctName to name of acct
          set acctEmail to user name of acct
          if preferredAccount is not "" and acctName is preferredAccount then
            set senderAddress to (full name of acct) & " <" & acctEmail & ">"
            do shell script "echo '[send-email] using account: " & acctName & "' >> /tmp/admin-skills/send-email.log"
            exit repeat
          end if
          if fallbackAddress is "" then
            set fallbackAddress to (full name of acct) & " <" & acctEmail & ">"
          end if
        end try
      end repeat
      if senderAddress is "" then
        set senderAddress to fallbackAddress
        do shell script "echo '[send-email] using fallback account' >> /tmp/admin-skills/send-email.log"
      end if

      set newMessage to make new outgoing message with properties {subject: emailSubject, content: emailBody, visible: false}
      tell newMessage
        make new to recipient with properties {address: toAddress}
        if senderAddress is not "" then
          set sender to senderAddress
        end if
      end tell
      send newMessage
      do shell script "echo '[send-email] SENT' >> /tmp/admin-skills/send-email.log"
    end tell
  end timeout

  return "Sent to " & toAddress
end run
