# powerwatch

A macOS command-line tool that monitors power source changes (AC ↔ Battery) in real-time and sends notifications to Slack.

[한국어 문서](README-ko.md)

## Features

- Real-time detection of macOS power source changes
- Slack notifications (DM or channel) when switching between AC power ↔ Battery
- Runs continuously in the background

## Requirements

- macOS
- Swift 6.2 or later
- Slack Bot Token and permissions

## Slack Bot Setup

### 1. Create Slack App and Get Bot Token

1. Visit [Slack API page](https://api.slack.com/apps) and click "Create New App"
2. Select "From scratch"
3. Enter app name (e.g., "PowerWatch Bot")
4. Select workspace and click "Create App"
5. Select "OAuth & Permissions" from the left menu
6. Add the following scopes under "Bot Token Scopes":
   - `chat:write` - Permission to send messages
   - `channels:read` - Read channel information (if sending to channels)
7. Click "Install to Workspace" at the top of the page
8. Approve permissions and copy the "Bot User OAuth Token" (format: `xoxb-...`)

### 2. Get SLACK_TARGET Value

#### Send to DM (User ID)

1. Click on the user's profile in Slack desktop app
2. Select "More" → "Copy member ID"
3. The copied value is the user ID (format: `U01234ABCDE`)

Or via web browser:
1. Open Slack web ([workspace].slack.com)
2. Open DM page with the user
3. Get user ID from URL: `https://[workspace].slack.com/messages/U01234ABCDE`

#### Send to Channel (Channel ID)

1. Open the channel in Slack desktop app
2. Click channel name → Copy channel ID at the bottom of popup
3. Format: `C01234ABCDE`

Or via web browser:
1. Get from channel page URL: `https://[workspace].slack.com/archives/C01234ABCDE`

**Note:** You must invite the bot to the channel to send messages:
```
/invite @PowerWatch Bot
```

## Build

```bash
swift build
```

## Configuration

You can provide the required Slack Bot Token and Target in two ways:

### Method 1: Using Configuration File (Recommended)

1. Copy `config.json.sample` to `config.json`:
```bash
cp config.json.sample config.json
```

2. Edit `config.json` with your actual values:
```json
{
  "slackBotToken": "xoxb-your-token-here",
  "slackTarget": "U01234ABCDE"
}
```

**Note:** The `config.json` file is included in `.gitignore` and won't be committed to Git.

### Method 2: Using Environment Variables

Set environment variables when running:

```bash
SLACK_BOT_TOKEN=xoxb-your-token-here SLACK_TARGET=U01234ABCDE swift run
```

Or run the compiled binary directly:

```bash
SLACK_BOT_TOKEN=xoxb-your-token-here SLACK_TARGET=U01234ABCDE .build/debug/powerwatch
```

**Priority:** If environment variables are set, they will be used. Otherwise, the `config.json` file will be read.

## Configuration Values

| Value | Description | Example |
|------|------|------|
| `slackBotToken` / `SLACK_BOT_TOKEN` | Slack Bot OAuth Token | `xoxb-1234567890-1234567890123-abcdefghijklmnopqrstuvwx` |
| `slackTarget` / `SLACK_TARGET` | Slack user ID (DM) or channel ID | `U01234ABCDE` (DM) or `C01234ABCDE` (channel) |

If values cannot be found in both environment variables and configuration file, the program will not run.

## Running

Using configuration file:
```bash
swift run
```

Using environment variables:
```bash
SLACK_BOT_TOKEN=xoxb-your-token-here SLACK_TARGET=U01234ABCDE swift run
```

## Usage Examples

### DM notification with config file:
```bash
# After setting up config.json
.build/debug/powerwatch
```

### Channel notification with environment variables:
```bash
export SLACK_BOT_TOKEN=xoxb-1234567890-1234567890123-abcdefghijklmnopqrstuvwx
export SLACK_TARGET=C01234ABCDE
.build/debug/powerwatch
```

When running, you will receive messages like:
- At startup: `전원 감시 시작: AC` (or `BATTERY`)
- On power change: `🔌 전원 상태 변경: AC → BATTERY` (or vice versa)

## Background Execution

To run as a background service on macOS, use LaunchAgent:

### Method 1: Using config.json (Recommended)

1. Set up `config.json` file (see Configuration section above)

2. Create `~/Library/LaunchAgents/com.powerwatch.plist`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.powerwatch</string>
    <key>ProgramArguments</key>
    <array>
        <string>/path/to/.build/debug/powerwatch</string>
    </array>
    <key>WorkingDirectory</key>
    <string>/path/to/powerwatch</string>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
</dict>
</plist>
```

### Method 2: Using Environment Variables

Create `~/Library/LaunchAgents/com.powerwatch.plist` with environment variables:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.powerwatch</string>
    <key>ProgramArguments</key>
    <array>
        <string>/path/to/.build/debug/powerwatch</string>
    </array>
    <key>EnvironmentVariables</key>
    <dict>
        <key>SLACK_BOT_TOKEN</key>
        <string>xoxb-your-token-here</string>
        <key>SLACK_TARGET</key>
        <string>U01234ABCDE</string>
    </dict>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
</dict>
</plist>
```

### LaunchAgent Management

Load LaunchAgent:
```bash
launchctl load ~/Library/LaunchAgents/com.powerwatch.plist
```

Unload LaunchAgent:
```bash
launchctl unload ~/Library/LaunchAgents/com.powerwatch.plist
```

## Architecture

- **Slack Integration**: The `Slack` struct uses Slack Web API (`chat.postMessage`) to send messages
- **Power Monitoring**: Uses IOKit's `IOPSNotificationCreateRunLoopSource` to detect power source state changes
- **Real-time Detection**: Runs in an infinite loop via `CFRunLoopRun()` and receives power change events through IOKit callbacks

## License

Apache License 2.0 - see [LICENSE](LICENSE) file for details

## Troubleshooting

### "Need SLACK_BOT_TOKEN and SLACK_TARGET" Error
- Configuration not found in both environment variables and `config.json` file.
- Check environment variables: `echo $SLACK_BOT_TOKEN` and `echo $SLACK_TARGET`
- Check config file: `cat config.json` (verify file exists and has correct format)

### Bot Sends Messages to Itself
- Make sure `SLACK_TARGET` contains the recipient user's ID, not the bot's own ID.

### "Slack error" Messages
- Verify that the Bot Token is valid.
- If sending to a channel, make sure the bot has been invited to that channel.
