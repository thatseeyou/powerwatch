# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

`powerwatch` is a macOS command-line tool that monitors power source changes (AC ↔ Battery) and sends notifications to Slack. It uses IOKit's power source APIs to detect changes in real-time and runs continuously in the background.

## Architecture

The application consists of two main components:

1. **Slack Integration** (`Slack` struct): Handles posting messages to Slack channels or DMs using the Slack Web API
2. **Power Monitoring** (`main` function): Uses IOKit's `IOPSNotificationCreateRunLoopSource` to register callbacks for power source state changes

The app runs an infinite run loop (`CFRunLoopRun()`) that responds to IOKit power notifications. When the power source changes, it compares the new state with the cached previous state and sends a Slack notification if different.

## Building and Running

Build the executable:
```bash
swift build
```

Run the tool (requires environment variables):
```bash
SLACK_BOT_TOKEN=xoxb-your-token SLACK_TARGET=U123456 swift run
```

Or run the compiled binary:
```bash
SLACK_BOT_TOKEN=xoxb-your-token SLACK_TARGET=U123456 .build/debug/powerwatch
```

## Environment Variables

- `SLACK_BOT_TOKEN`: Slack bot OAuth token (starts with `xoxb-`)
- `SLACK_TARGET`: Slack user ID (starts with `U`) for DMs, or channel ID (starts with `C`) for channels

The app will fatal error if either variable is missing.

## Code Notes

- The app uses Swift 6.2 minimum version
- All code is in a single file: [Sources/powerwatch/powerwatch.swift](Sources/powerwatch/powerwatch.swift)
- Power source detection prioritizes the first power source from IOKit (sufficient for most laptops)
- The `currentPowerSource()` function returns "AC", "BATTERY", or "UNKNOWN" strings
- Korean comments and messages are present in the codebase (전원 = power)
