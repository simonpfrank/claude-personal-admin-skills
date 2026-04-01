-- send-imessage.applescript
-- Sends an iMessage to a contact by name or phone number
-- Usage: osascript send-imessage.applescript "recipient" "message body"

on run argv
  if (count of argv) < 2 then
    return "ERROR: Usage: send-imessage.applescript <recipient> <message>"
  end if

  set recipient to item 1 of argv
  set messageBody to item 2 of argv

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
