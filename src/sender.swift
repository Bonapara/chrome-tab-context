import Cocoa
import Darwin
import OSAKit

private let scriptResourceName = "chrome-tab-context"
private let scriptResourceExtension = "jxa"
private let lockFilePath = "/tmp/com.bonapara.chromeTabContext.lock"

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var lockFileDescriptor: Int32 = -1
    private var suppressAlerts: Bool {
        CommandLine.arguments.contains("--no-alerts")
            || ProcessInfo.processInfo.environment["CHROME_TAB_CONTEXT_NO_ALERTS"] == "1"
            || ProcessInfo.processInfo.environment["CODEX_CHROME_TAB_NO_ALERTS"] == "1"
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        DispatchQueue.main.async {
            self.runOnce()
        }
    }

    private func runOnce() {
        defer {
            releaseRunLock()
            NSApp.terminate(nil)
        }

        guard acquireRunLock() else {
            return
        }

        do {
            let result = try runCaptureScript()
            if CommandLine.arguments.contains("--cleanup-only") {
                print(result)
                return
            }

            print(result)
            if !suppressAlerts {
                notify(
                    title: "Chrome tab context copied",
                    subtitle: "",
                    message: "The context prompt is on your clipboard."
                )
            }
        } catch {
            showFailure(error)
        }
    }

    private func acquireRunLock() -> Bool {
        lockFileDescriptor = open(lockFilePath, O_CREAT | O_RDWR, S_IRUSR | S_IWUSR)
        guard lockFileDescriptor >= 0 else {
            return true
        }

        if flock(lockFileDescriptor, LOCK_EX | LOCK_NB) == 0 {
            return true
        }

        close(lockFileDescriptor)
        lockFileDescriptor = -1
        return false
    }

    private func releaseRunLock() {
        guard lockFileDescriptor >= 0 else {
            return
        }

        flock(lockFileDescriptor, LOCK_UN)
        close(lockFileDescriptor)
        lockFileDescriptor = -1
    }

    private func runCaptureScript() throws -> String {
        guard let scriptURL = Bundle.main.url(
            forResource: scriptResourceName,
            withExtension: scriptResourceExtension
        ) else {
            throw NSError(
                domain: "ChromeTabContext",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "Missing bundled capture script."]
            )
        }

        let source = try String(contentsOf: scriptURL, encoding: .utf8)
        let wrappedSource = """
        var __chromeTabContextNativeWrapper = true;
        \(source)
        """
        guard let language = OSALanguage(forName: "JavaScript") else {
            throw NSError(
                domain: "ChromeTabContext",
                code: 2,
                userInfo: [NSLocalizedDescriptionKey: "JavaScript for Automation is not available."]
            )
        }

        var compileError: NSDictionary?
        let script = OSAScript(source: wrappedSource, language: language)
        if !script.compileAndReturnError(&compileError) {
            throw scriptError("Could not compile capture script.", compileError)
        }

        var executionError: NSDictionary?
        let result = script.executeAndReturnError(&executionError)
        if let executionError {
            throw scriptError("Could not run capture script.", executionError)
        }

        return result?.stringValue ?? ""
    }

    private func scriptError(_ fallback: String, _ errorInfo: NSDictionary?) -> Error {
        let message = errorInfo?[OSAScriptErrorMessage] as? String
            ?? errorInfo?[NSLocalizedDescriptionKey] as? String
            ?? fallback

        return NSError(
            domain: "ChromeTabContext",
            code: 3,
            userInfo: [NSLocalizedDescriptionKey: message]
        )
    }

    private func notify(title: String, subtitle: String, message: String) {
        let notification = NSUserNotification()
        notification.title = title
        notification.subtitle = subtitle
        notification.informativeText = message
        NSUserNotificationCenter.default.deliver(notification)
    }

    private func showFailure(_ error: Error) {
        guard !suppressAlerts else {
            print("failed: \(error.localizedDescription)")
            return
        }

        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Chrome Tab Context failed."
        alert.informativeText = error.localizedDescription
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
