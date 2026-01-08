# powerwatch

macOS 전원 상태 변경(AC ↔ Battery)을 실시간으로 모니터링하고 Slack으로 알림을 보내는 커맨드라인 도구입니다.

## 기능

- macOS의 전원 상태 변경을 실시간으로 감지
- AC 전원 ↔ 배터리 전환 시 Slack DM 또는 채널로 알림 전송
- 백그라운드에서 지속적으로 실행

## 요구사항

- macOS
- Swift 6.2 이상
- Slack Bot Token 및 권한 설정

## Slack Bot 설정

### 1. Slack App 생성 및 Bot Token 발급

1. [Slack API 페이지](https://api.slack.com/apps)에 접속하여 "Create New App" 클릭
2. "From scratch" 선택
3. App 이름 입력 (예: "PowerWatch Bot")
4. Workspace 선택 후 "Create App" 클릭
5. 좌측 메뉴에서 "OAuth & Permissions" 선택
6. "Scopes" 섹션의 "Bot Token Scopes"에 다음 권한 추가:
   - `chat:write` - 메시지 전송 권한
   - `channels:read` - 채널 정보 읽기 (채널에 메시지 보낼 경우)
7. 페이지 상단의 "Install to Workspace" 버튼 클릭
8. 권한 승인 후 "Bot User OAuth Token" 복사 (형식: `xoxb-...`)

### 2. SLACK_TARGET 값 얻기

#### DM으로 보내기 (사용자 ID)

1. Slack 데스크톱 앱에서 알림받을 사용자의 프로필 클릭
2. "More" → "Copy member ID" 선택
3. 복사된 값이 사용자 ID (형식: `U01234ABCDE`)

또는 웹 브라우저 방법:
1. Slack 웹([workspace].slack.com)에 접속
2. 알림받을 사용자와의 DM 페이지 열기
3. URL에서 사용자 ID 확인: `https://[workspace].slack.com/messages/U01234ABCDE`

#### 채널로 보내기 (채널 ID)

1. Slack 데스크톱 앱에서 알림받을 채널 열기
2. 채널 이름 클릭 → 팝업 하단의 채널 ID 복사
3. 형식: `C01234ABCDE`

또는 웹 브라우저 방법:
1. 채널 페이지의 URL에서 확인: `https://[workspace].slack.com/archives/C01234ABCDE`

**참고:** Bot을 채널에 초대해야 메시지를 보낼 수 있습니다:
```
/invite @PowerWatch Bot
```

## 빌드

```bash
swift build
```

## 설정

프로그램 실행에 필요한 Slack Bot Token과 Target을 두 가지 방법으로 제공할 수 있습니다:

### 방법 1: 설정 파일 사용 (권장)

1. `config.json.sample` 파일을 `config.json`으로 복사:
```bash
cp config.json.sample config.json
```

2. `config.json` 파일에 실제 값 입력:
```json
{
  "slackBotToken": "xoxb-your-token-here",
  "slackTarget": "U01234ABCDE"
}
```

**참고:** `config.json` 파일은 `.gitignore`에 포함되어 있어 Git에 커밋되지 않습니다.

### 방법 2: 환경 변수 사용

환경 변수를 설정하여 실행:

```bash
SLACK_BOT_TOKEN=xoxb-your-token-here SLACK_TARGET=U01234ABCDE swift run
```

또는 빌드된 바이너리 직접 실행:

```bash
SLACK_BOT_TOKEN=xoxb-your-token-here SLACK_TARGET=U01234ABCDE .build/debug/powerwatch
```

**우선순위:** 환경 변수가 설정되어 있으면 환경 변수를 사용하고, 없으면 `config.json` 파일에서 읽습니다.

## 설정 값

| 값 | 설명 | 예시 |
|------|------|------|
| `slackBotToken` / `SLACK_BOT_TOKEN` | Slack Bot OAuth Token | `xoxb-1234567890-1234567890123-abcdefghijklmnopqrstuvwx` |
| `slackTarget` / `SLACK_TARGET` | Slack 사용자 ID (DM) 또는 채널 ID | `U01234ABCDE` (DM) 또는 `C01234ABCDE` (채널) |

환경 변수와 설정 파일 모두에서 값을 찾을 수 없으면 프로그램이 실행되지 않습니다.

## 실행

설정 파일 사용 시:
```bash
swift run
```

환경 변수 사용 시:
```bash
SLACK_BOT_TOKEN=xoxb-your-token-here SLACK_TARGET=U01234ABCDE swift run
```

## 사용 예시

### 설정 파일로 DM 알림 받기:
```bash
# config.json 파일 설정 후
.build/debug/powerwatch
```

### 환경 변수로 채널 알림 받기:
```bash
export SLACK_BOT_TOKEN=xoxb-1234567890-1234567890123-abcdefghijklmnopqrstuvwx
export SLACK_TARGET=C01234ABCDE
.build/debug/powerwatch
```

실행되면 다음과 같은 메시지를 받게 됩니다:
- 시작 시: `전원 감시 시작: AC` (또는 `BATTERY`)
- 전원 변경 시: `🔌 전원 상태 변경: AC → BATTERY` (또는 반대)

## 백그라운드 실행

macOS에서 백그라운드 서비스로 실행하려면 LaunchAgent를 사용할 수 있습니다:

### 방법 1: config.json 사용 (권장)

1. `config.json` 파일 설정 (위 설정 섹션 참조)

2. `~/Library/LaunchAgents/com.powerwatch.plist` 파일 생성:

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

### 방법 2: 환경 변수 사용

`~/Library/LaunchAgents/com.powerwatch.plist` 파일에 환경 변수 포함:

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

### LaunchAgent 관리

LaunchAgent 등록:
```bash
launchctl load ~/Library/LaunchAgents/com.powerwatch.plist
```

LaunchAgent 제거:
```bash
launchctl unload ~/Library/LaunchAgents/com.powerwatch.plist
```

## 아키텍처

- **Slack 통합**: `Slack` 구조체가 Slack Web API (`chat.postMessage`)를 사용하여 메시지 전송
- **전원 모니터링**: IOKit의 `IOPSNotificationCreateRunLoopSource`를 사용하여 전원 상태 변경 감지
- **실시간 감지**: `CFRunLoopRun()`을 통해 무한 루프로 실행되며 IOKit 콜백으로 전원 변경 이벤트 수신

## 라이선스

Apache License 2.0 - 자세한 내용은 [LICENSE](LICENSE) 파일을 참조하세요

## 문제 해결

### "Need SLACK_BOT_TOKEN and SLACK_TARGET" 오류
- 환경 변수와 `config.json` 파일 모두에서 설정을 찾을 수 없습니다.
- 환경 변수 확인: `echo $SLACK_BOT_TOKEN` 및 `echo $SLACK_TARGET`
- 설정 파일 확인: `cat config.json` (파일이 존재하고 올바른 형식인지 확인)

### Bot이 자기 자신에게 메시지를 보냄
- `SLACK_TARGET`에 Bot 자신의 ID가 아닌 알림받을 사용자의 ID를 입력했는지 확인하세요.

### "Slack error" 메시지
- Bot Token이 유효한지 확인하세요.
- 채널에 메시지를 보낼 경우 Bot이 해당 채널에 초대되었는지 확인하세요.
