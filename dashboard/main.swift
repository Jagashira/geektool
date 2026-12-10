import AppKit
import WebKit

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let ink = NSColor(calibratedRed: 0.47, green: 0.89, blue: 0.79, alpha: 1)
let panel = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 356, height: 414),
                     styleMask: [.borderless], backing: .buffered, defer: false)
panel.isOpaque = false
panel.backgroundColor = .clear
panel.hasShadow = true
panel.ignoresMouseEvents = true
panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) - 1)
panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]

let stack = NSStackView()
stack.orientation = .vertical
stack.alignment = .leading
stack.spacing = 18
stack.edgeInsets = NSEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)
panel.contentView = stack

func label(_ value: String, size: CGFloat, color: NSColor = .white, mono: Bool = false) -> NSTextField {
    let field = NSTextField(labelWithString: value)
    field.font = mono ? .monospacedSystemFont(ofSize: size, weight: .medium)
                     : .systemFont(ofSize: size, weight: .semibold)
    field.textColor = color
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black
    shadow.shadowBlurRadius = 4
    shadow.shadowOffset = NSSize(width: 0, height: -1)
    field.shadow = shadow
    stack.addArrangedSubview(field)
    return field
}

let metrics = label("システム情報を取得中…", size: 20, mono: true)
metrics.maximumNumberOfLines = 0
let weather = label("天気を取得中…", size: 20, mono: true)
let scripts = Bundle.main.resourceURL!

func webWidget(_ file: String, width: CGFloat, height: CGFloat) -> NSWindow {
    let frame = NSRect(x: 0, y: 0, width: width, height: height)
    let window = NSWindow(contentRect: frame, styleMask: .borderless, backing: .buffered, defer: false)
    window.isOpaque = false
    window.backgroundColor = .clear
    window.hasShadow = false
    window.ignoresMouseEvents = true
    window.level = panel.level
    window.collectionBehavior = panel.collectionBehavior
    let web = WKWebView(frame: frame)
    // Disable WebKit's page backing fill so transparent CSS reveals the desktop.
    web.setValue(false, forKey: "drawsBackground")
    web.underPageBackgroundColor = .clear
    web.loadFileURL(scripts.appendingPathComponent(file), allowingReadAccessTo: scripts)
    window.contentView = web
    window.orderBack(nil)
    return window
}
let dial = webWidget("clock.html", width: 360, height: 456)
let calendar = webWidget("calendar.html", width: 340, height: 300)
let topInsetFraction: CGFloat = 0.24
let sideOffsetFraction: CGFloat = 1.0 / 3

func place() {
    guard let frame = NSScreen.main?.visibleFrame else { return }
    let top = frame.maxY - frame.height * topInsetFraction
    let size = stack.fittingSize
    panel.setContentSize(NSSize(width: ceil(size.width) + 4, height: ceil(size.height) + 4))
    let sideCenterOffset = frame.width * sideOffsetFraction
    panel.setFrameTopLeftPoint(NSPoint(x: frame.midX - sideCenterOffset - panel.frame.width / 2, y: top))
    dial.setFrameTopLeftPoint(NSPoint(x: frame.midX - dial.frame.width / 2, y: top))
    calendar.setFrameTopLeftPoint(NSPoint(x: frame.midX + sideCenterOffset - calendar.frame.width / 2, y: top))
}
func collect(_ name: String, receive: @escaping (String) -> Void) {
    DispatchQueue.global(qos: .utility).async {
        let process = Process()
        let pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: "/bin/zsh")
        process.arguments = [scripts.appendingPathComponent(name).path]
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        var output = ""
        if (try? process.run()) != nil {
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            if process.terminationStatus == 0 {
                output = String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        DispatchQueue.main.async { receive(output) }
    }
}

func refreshMetrics() {
    collect("sys.sh") { output in
        metrics.stringValue = output.isEmpty ? "システム情報を取得できません" : output
        place()
    }
}
func refreshWeather() {
    collect("weather.sh") { output in
        weather.stringValue = output.isEmpty || output.hasPrefix("--") ? "天気を取得できません" : output
        place()
    }
}

let menu = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
menu.button?.title = "Desk"
menu.menu = NSMenu()
menu.menu?.addItem(withTitle: "ダッシュボードを終了", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
place()
panel.orderBack(nil)
refreshMetrics()
refreshWeather()
Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { _ in refreshMetrics() }
Timer.scheduledTimer(withTimeInterval: 600, repeats: true) { _ in refreshWeather() }
app.run()
