import Foundation
import IOKit.ps

struct Config: Codable {
    let slackBotToken: String
    let slackTarget: String
}

func loadConfig() -> Config? {
    let configPath = "config.json"
    guard let data = try? Data(contentsOf: URL(fileURLWithPath: configPath)) else {
        return nil
    }
    return try? JSONDecoder().decode(Config.self, from: data)
}

struct Slack {
    let token: String
    let channel: String  // DM이면 사용자 ID(U...), 채널이면 C...

    func post(text: String) {
        var req: URLRequest = URLRequest(url: URL(string: "https://slack.com/api/chat.postMessage")!)
        req.httpMethod = "POST"
        req.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.addValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = ["channel": channel, "text": text]
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)

        URLSession.shared.dataTask(with: req) { data, _, err in
            if let err = err {
                fputs("Slack error: \(err)\n", stderr)
                return
            }
            guard let data = data else { return }
            // 필요하면 Slack 응답(ok 등)을 파싱해서 로깅 가능
            _ = data
        }.resume()
    }
}

func currentPowerSource() -> String {
    guard let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
          let list = IOPSCopyPowerSourcesList(snapshot)?.takeRetainedValue() as? [CFTypeRef]
    else { return "UNKNOWN" }

    // 노트북이면 보통 1개가 핵심. 여러 개면 "현재 사용중"을 찾아야 하지만, 간단히 첫 항목 기반.
    guard let ps = list.first,
          let desc = IOPSGetPowerSourceDescription(snapshot, ps)?.takeUnretainedValue() as? [String: Any]
    else { return "UNKNOWN" }

    // kIOPSPowerSourceStateKey 값이 "AC Power" / "Battery Power"
    let state = desc[kIOPSPowerSourceStateKey as String] as? String ?? "UNKNOWN"
    if state.contains("AC") { return "AC" }
    if state.contains("Battery") { return "BATTERY" }
    return state
}

// 전역 변수로 상태 관리 (C 콜백에서 접근 가능하도록)
// nonisolated(unsafe): IOKit 콜백은 메인 스레드에서 동기적으로 실행되므로 안전
nonisolated(unsafe) var globalLast: String = ""
nonisolated(unsafe) var globalSlack: Slack? = nil

@main
struct PowerWatch {
    static func main() {
        var token = ProcessInfo.processInfo.environment["SLACK_BOT_TOKEN"] ?? ""
        var channel = ProcessInfo.processInfo.environment["SLACK_TARGET"] ?? ""

        // 환경 변수가 없으면 config.json에서 읽기
        if token.isEmpty || channel.isEmpty {
            if let config = loadConfig() {
                token = config.slackBotToken
                channel = config.slackTarget
            }
        }

        if token.isEmpty || channel.isEmpty {
            fatalError("Need SLACK_BOT_TOKEN and SLACK_TARGET (DM userId U... or channelId C...)\nProvide via environment variables or config.json file")
        }

        let slack = Slack(token: token, channel: channel)
        globalSlack = slack

        globalLast = currentPowerSource()
        slack.post(text: "전원 감시 시작: \(globalLast)")

        let callback: IOPowerSourceCallbackType = { _ in
            let cur = currentPowerSource()
            if cur != globalLast, let slack = globalSlack {
                slack.post(text: "🔌 전원 상태 변경: \(globalLast) → \(cur)")
                globalLast = cur
            }
        }

        guard let runLoopSource = IOPSNotificationCreateRunLoopSource(callback, nil)?.takeRetainedValue() else {
            fatalError("Failed to create IOPS notification source")
        }

        CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .defaultMode)
        CFRunLoopRun()
    }
}
