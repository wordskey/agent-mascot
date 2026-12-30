
import AppKit
import AVFoundation

let folderPath = FileManager.default.homeDirectoryForCurrentUser.path + "/.agent-mascot"

final class MascotView: NSView, NSTextFieldDelegate {
    var icon: NSImage?
    var player: AVPlayer?
    var playerLayer: AVPlayerLayer?
    var working = false
    var bubbleText = ""
    var bubbleUntil = Date.distantPast
    var lastStatus = ""
    var lastNotification = ""
    var lastReply = ""
    var lastPoll = Date.distantPast
    var updating = false
    var lastUpdateCheck = Date.distantPast
    var dragStart: NSPoint?
    var windowStart: NSPoint?
    var didDrag = false
    var inputPanel: NSPanel?
    var inputField: NSTextField?

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        icon = NSImage(contentsOfFile: folderPath + "/idle.png")
        setupVideo()
        Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in self?.poll() }
    }
    required init?(coder: NSCoder) { fatalError() }

    func setupVideo() {
        let path = folderPath + "/working.mp4"
        guard FileManager.default.fileExists(atPath: path) else { return }
        let item = AVPlayerItem(url: URL(fileURLWithPath: path))
        let p = AVPlayer(playerItem: item); p.isMuted = true
        NotificationCenter.default.addObserver(forName: AVPlayerItem.didPlayToEndTimeNotification, object: item, queue: .main) { _ in p.seek(to: .zero); p.play() }
        let layer = AVPlayerLayer(player: p)
        layer.videoGravity = .resizeAspectFill; layer.masksToBounds = true
        layer.opacity = 0.75; layer.isHidden = true
        self.layer?.addSublayer(layer); player = p; playerLayer = layer
    }

    func checkSelfUpdate() {
        if updating || Date().timeIntervalSince(lastUpdateCheck) < 5 { return }
        lastUpdateCheck = Date()
        let fm = FileManager.default
        let source = folderPath + "/main.swift", binary = folderPath + "/AgentMascot"
        guard let s = (try? fm.attributesOfItem(atPath: source))?[.modificationDate] as? Date,
              let b = (try? fm.attributesOfItem(atPath: binary))?[.modificationDate] as? Date,
              s > b.addingTimeInterval(2) else { return }
        updating = true
        DispatchQueue.global(qos: .userInitiated).async {
            let c = Process(); c.executableURL = URL(fileURLWithPath: "/usr/bin/swiftc")
            c.arguments = [source, "-o", folderPath + "/AgentMascot.new"]
            c.currentDirectoryURL = URL(fileURLWithPath: folderPath)
            try? c.run(); c.waitUntilExit()
            DispatchQueue.main.async {
                if c.terminationStatus == 0 {
                    try? fm.removeItem(atPath: binary)
                    try? fm.moveItem(atPath: folderPath + "/AgentMascot.new", toPath: binary)
                    let l = Process(); l.executableURL = URL(fileURLWithPath: binary)
                    l.currentDirectoryURL = URL(fileURLWithPath: folderPath)
                    try? l.run(); NSApp.terminate(nil)
                } else { self.updating = false }
            }
        }
    }

    func poll() {
        checkSelfUpdate()
        if Date().timeIntervalSince(lastPoll) < 1 { return }
        lastPoll = Date()
        if let raw = try? String(contentsOfFile: folderPath + "/stato.txt", encoding: .utf8) {
            let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty && text != lastStatus {
                lastStatus = text
                let lower = text.lowercased()
                working = ["sto ", "lavor", "prepar", "controll", "scriv", "progett", "cerc", "creand", "aggiorn", "install", "costru"].contains { lower.contains($0) }
                bubbleText = text; bubbleUntil = Date().addingTimeInterval(working ? 60 : 10)
                resizeForBubble(); needsDisplay = true
            }
        }
        if let raw = try? String(contentsOfFile: folderPath + "/notifiche.txt", encoding: .utf8) {
            let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty && text != lastNotification {
                lastNotification = text
                bubbleText = "🔔 " + text; bubbleUntil = Date().addingTimeInterval(30)
                resizeForBubble(); needsDisplay = true
            }
        }
        if let raw = try? String(contentsOfFile: folderPath + "/risposta.txt", encoding: .utf8) {
            let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty && text != lastReply {
                lastReply = text; working = false
                bubbleText = text; bubbleUntil = Date().addingTimeInterval(40)
                resizeForBubble(); needsDisplay = true
            }
        }
        if !bubbleText.isEmpty && Date() >= bubbleUntil {
            bubbleText = ""; working = false; resizeForBubble(); needsDisplay = true
        }
        updateVideo()
    }

    func resizeForBubble() {
        guard let win = window else { return }
        let show = !bubbleText.isEmpty
        let target = NSSize(width: show ? 260 : 96, height: show ? 190 : 96)
        if win.frame.size != target {
            var f = win.frame
            f.origin.x += (f.width - target.width) / 2
            f.origin.y += f.height - target.height
            f.size = target
            win.setFrame(f, display: true)
        }
    }

    func iconRect() -> NSRect {
        let d: CGFloat = 84
        return NSRect(x: bounds.midX - d/2, y: bounds.height - d - 6, width: d, height: d)
    }

    func updateVideo() {
        guard let layer = playerLayer else { return }
        layer.isHidden = !working
        if working {
            layer.frame = iconRect(); layer.cornerRadius = 42; player?.play()
        } else { player?.pause() }
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        let r = iconRect()
        // alone Liquid Glass trasparente
        let halo = NSBezierPath(ovalIn: r.insetBy(dx: -4, dy: -4))
        NSColor.white.withAlphaComponent(0.10).setFill(); halo.fill()
        NSColor.white.withAlphaComponent(0.55).setStroke(); halo.lineWidth = 1.2; halo.stroke()
        if !working, let img = icon {
            NSGraphicsContext.saveGraphicsState()
            NSBezierPath(ovalIn: r).addClip()
            img.draw(in: r, from: .zero, operation: .sourceOver, fraction: 0.65)
            NSGraphicsContext.restoreGraphicsState()
            let rim = NSBezierPath(ovalIn: r)
            NSColor.white.withAlphaComponent(0.7).setStroke(); rim.lineWidth = 1.5; rim.stroke()
        }
        if !bubbleText.isEmpty {
            let font = NSFont.systemFont(ofSize: 13, weight: .semibold)
            let measureStyle = NSMutableParagraphStyle(); measureStyle.alignment = .center; measureStyle.lineBreakMode = .byWordWrapping
            let measureAttrs: [NSAttributedString.Key: Any] = [.font: font, .paragraphStyle: measureStyle]
            let textSize = (bubbleText as NSString).boundingRect(
                with: NSSize(width: 220, height: 80),
                options: [.usesLineFragmentOrigin, .usesFontLeading], attributes: measureAttrs).size
            let bw = min(bounds.width - 16, max(70, ceil(textSize.width) + 28))
            let bh = min(84, max(34, ceil(textSize.height) + 20))
            let bubble = NSRect(x: bounds.midX - bw/2, y: bounds.height - 96 - bh, width: bw, height: bh)
            let path = NSBezierPath(roundedRect: bubble, xRadius: 18, yRadius: 18)
            NSColor.windowBackgroundColor.withAlphaComponent(0.32).setFill(); path.fill()
            NSColor.white.withAlphaComponent(0.6).setStroke(); path.lineWidth = 1.2; path.stroke()
            let style = NSMutableParagraphStyle(); style.alignment = .center; style.lineBreakMode = .byWordWrapping
            let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 13, weight: .semibold),
                                                        .foregroundColor: NSColor.labelColor, .paragraphStyle: style]
            (bubbleText as NSString).draw(in: bubble.insetBy(dx: 12, dy: 10), withAttributes: attrs)
        }
    }

    override func mouseDown(with event: NSEvent) {
        dragStart = NSEvent.mouseLocation
        windowStart = window?.frame.origin
        didDrag = false
    }
    override func mouseDragged(with event: NSEvent) {
        guard let start = dragStart, let origin = windowStart, let win = window else { return }
        let now = NSEvent.mouseLocation
        let dx = now.x - start.x, dy = now.y - start.y
        if abs(dx) + abs(dy) > 3 { didDrag = true }
        if didDrag { win.setFrameOrigin(NSPoint(x: origin.x + dx, y: origin.y + dy)) }
    }
    override func mouseUp(with event: NSEvent) {
        if !didDrag { openAgent() }
        if didDrag, let win = window {
            UserDefaults.standard.set(win.frame.origin.x, forKey: "falcoX")
            UserDefaults.standard.set(win.frame.origin.y, forKey: "falcoY")
        }
        dragStart = nil; windowStart = nil; didDrag = false
    }

    override func rightMouseDown(with event: NSEvent) { openAgent() }

    @objc func openAgentAction() { openAgent() }
    @objc func closeAction() { NSApp.terminate(nil) }

    @objc func writeAction() {
        // Quick chat di your agent: Option + Spazio, sopra le altre app.
        let trusted = AXIsProcessTrusted()
        if trusted {
            let src = CGEventSource(stateID: .hidSystemState)
            if let down = CGEvent(keyboardEventSource: src, virtualKey: 49, keyDown: true),
               let up = CGEvent(keyboardEventSource: src, virtualKey: 49, keyDown: false) {
                down.flags = .maskAlternate; up.flags = .maskAlternate
                down.post(tap: .cghidEventTap); up.post(tap: .cghidEventTap)
                bubbleText = "Scrivimi pure: ti rispondo breve qui in Quick chat"
                bubbleUntil = Date().addingTimeInterval(8)
                resizeForBubble(); needsDisplay = true
                return
            }
        }
        // Senza permesso Accessibilità non posso premere la scorciatoia:
        // apro your agent e spiego la scorciatoia manuale.
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
        bubbleText = "Attiva AgentMascot in Accessibilità, poi riprova tasto destro"
        bubbleUntil = Date().addingTimeInterval(20)
        resizeForBubble(); needsDisplay = true
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    @objc func sendAction() {
        let text = (inputField?.stringValue ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        let stamp = ISO8601DateFormatter().string(from: Date())
        try? (stamp + "\n" + text).write(toFile: folderPath + "/messaggio.txt", atomically: true, encoding: .utf8)
        inputField?.stringValue = ""
        inputPanel?.orderOut(nil)
        working = true
        bubbleText = "Sto pensando…"
        bubbleUntil = Date().addingTimeInterval(180)
        resizeForBubble(); needsDisplay = true
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        if commandSelector == #selector(NSResponder.insertNewline(_:)) { sendAction(); return true }
        return false
    }

    func openAgent() {
        let fm = FileManager.default
        for folder in ["/Applications", fm.homeDirectoryForCurrentUser.path + "/Applications"] {
            if let items = try? fm.contentsOfDirectory(atPath: folder) {
                for item in items where item.lowercased().hasPrefix("muse") && item.hasSuffix(".app") {
                    let url = URL(fileURLWithPath: folder + "/" + item)
                    let config = NSWorkspace.OpenConfiguration(); config.activates = true
                    NSWorkspace.shared.openApplication(at: url, configuration: config) { _, _ in }
                    return
                }
            }
        }
        if let url = URL(string: "https://example.com") { NSWorkspace.shared.open(url) }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    func applicationDidFinishLaunching(_ notification: Notification) {
        let screen = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1512, height: 982)
        let defaults = UserDefaults.standard
        var origin = NSPoint(x: screen.maxX - 120, y: screen.maxY - 120)
        if defaults.object(forKey: "falcoX") != nil {
            origin = NSPoint(x: defaults.double(forKey: "falcoX"), y: defaults.double(forKey: "falcoY"))
        }
        window = NSWindow(contentRect: NSRect(origin: origin, size: NSSize(width: 96, height: 96)),
                          styleMask: [.borderless], backing: .buffered, defer: false)
        window.isOpaque = false; window.backgroundColor = .clear; window.hasShadow = false
        window.level = .statusBar
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
        window.isMovableByWindowBackground = false
        let view = MascotView(frame: window.contentView!.bounds)
        view.autoresizingMask = [.width, .height]
        window.contentView = view
        window.orderFrontRegardless()
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate(); app.delegate = delegate; app.run()
