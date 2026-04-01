-- send-imessage.applescript
-- Sends an iMessage to a contact by name or phone number
-- Message body is read from /tmp/admin-skills/imessage-body.txt to avoid shell escaping issues.
--
-- Usage: Write message to /tmp/admin-skills/imessage-body.txt first, then:
--   osascript send-imessage.applescript "recipient"

on run argv
  if (count of argv) < 1 then
    return "ERROR: Usage: send-imessage.applescript <recipient>"
  end if

  set recipient to item 1 of argv

  -- Read message body from temp file
  set bodyFile to "/tmp/admin-skills/imessage-body.txt"
  try
    set messageBody to do shell script "cat " & quoted form of bodyFile
  on error
    return "ERROR: Message body file not found at " & bodyFile & ". Write the message there first."
  end try

  if messageBody is "" then
    return "ERROR: Message body file is empty"
  end if

  try
    with timeout of 15 seconds
      tell application "Messages"
        set targetService to 1st service whose service type = iMessage
        set targetBuddy to buddy recipient of targetService
        send messageBody to targetBuddy
      end tell
    end timeout
  on error errMsg number errNum
    return "ERROR: " & errMsg & " (code " & errNum & ")"
  end try

  return "Sent"
end run
