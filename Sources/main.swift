import SwiftUI

// Runs a shell command; admin=true shows the macOS password prompt.
@discardableResult
func run(_ cmd: String, admin: Bool = false) -> (ok: Bool, out: String) {
    let p = Process(), pipe = Pipe()
    if admin {
        p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        p.arguments = ["-e", "do shell script \"\(cmd)\" with administrator privileges"]
    } else {
        p.executableURL = URL(fileURLWithPath: "/bin/sh")
        p.arguments = ["-c", cmd]
    }
    p.standardOutput = pipe; p.standardError = pipe
    do { try p.run() } catch { return (false, "") }
    p.waitUntilExit()
    let out = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
    return (p.terminationStatus == 0, out)
}

func workModeOn() -> Bool {
    run("pmset -g").out.range(of: #"SleepDisabled\s+1"#, options: .regularExpression) != nil
}

// See-through glass: Liquid Glass on macOS 26+, frosted blur on older Macs.
// Also makes the window itself transparent so the desktop shows through.
struct Glass: NSViewRepresentable {
    class Host: NSView {
        override func viewDidMoveToWindow() {
            guard let w = window else { return }
            w.isOpaque = false; w.backgroundColor = .clear
        }
    }
    func makeNSView(context: Context) -> NSView {
        let host = Host()
        let fx: NSView
        if #available(macOS 26, *) {
            let g = NSGlassEffectView()
            g.style = .clear; g.cornerRadius = 26
            g.tintColor = NSColor(red: 0.12, green: 0.09, blue: 0.26, alpha: 0.5)
            fx = g
        } else {
            let v = NSVisualEffectView()
            v.material = .hudWindow; v.blendingMode = .behindWindow; v.state = .active
            fx = v
        }
        fx.frame = host.bounds; fx.autoresizingMask = [.width, .height]
        host.addSubview(fx)
        return host
    }
    func updateNSView(_ v: NSView, context: Context) {}
}

struct ActionCard: View {
    let icon: String, title: String, subtitle: String, tint: Color
    var primary = false
    let action: () -> Void
    @State private var hover = false
    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon).font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(primary ? .black : tint)
                    .frame(width: 40, height: 40)
                    .background(primary ? tint : tint.opacity(0.15), in: RoundedRectangle(cornerRadius: 10))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.system(size: 14, weight: .semibold)).foregroundStyle(.white)
                    Text(subtitle).font(.system(size: 11.5)).foregroundStyle(.white.opacity(0.55))
                }
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(hover ? 0.7 : 0.3))
            }
            .padding(12)
            .background(Color.black.opacity(hover ? 0.32 : 0.42), in: RoundedRectangle(cornerRadius: 14))
            .shadow(color: .black.opacity(0.35), radius: 8, y: 4)
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(primary ? tint.opacity(0.6) : .white.opacity(0.14)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
        .animation(.easeOut(duration: 0.12), value: hover)
    }
}

struct ContentView: View {
    @State private var on = workModeOn()
    @State private var askShutdown = false
    @State private var askWork = false
    @State private var msg = ""
    @Environment(\.openWindow) private var openWindow
    let amber = Color(red: 0.95, green: 0.55, blue: 0.25) // AgentAwake amber

    // Returns false if the password prompt was cancelled, so the slider can reset.
    func startWork() -> Bool {
        guard run("pmset -a disablesleep 1", admin: true).ok else {
            msg = "Cancelled. No changes made."
            return false
        }
        run("pmset displaysleepnow"); NSApp.terminate(nil)
        return true
    }

    var body: some View {
        VStack(spacing: 18) {
            VStack(spacing: 8) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 84, height: 84)
                Text("AgentAwake").font(.system(size: 22, weight: .bold)).foregroundStyle(.white)
                HStack(spacing: 6) {
                    Circle().fill(on ? .green : .white.opacity(0.4)).frame(width: 7, height: 7)
                    Text(on ? "Agent Mode is on · Mac stays awake" : "Normal mode")
                        .font(.system(size: 12)).foregroundStyle(.white.opacity(0.65))
                }
            }
            VStack(spacing: 10) {
                ActionCard(icon: "sparkles", title: "Agent Mode",
                           subtitle: "Screen off, agents keep running", tint: amber, primary: true) { withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) { askWork = true } }
                ActionCard(icon: "sun.max.fill", title: "Back to Normal",
                           subtitle: "Restore normal sleep settings", tint: .cyan) {
                    if run("pmset -a disablesleep 0", admin: true).ok { on = workModeOn(); msg = "Normal sleep restored" }
                    else { msg = "Cancelled. No changes made." }
                }
                ActionCard(icon: "power", title: "Shut Down",
                           subtitle: "Restore sleep and turn off your Mac", tint: .red) { askShutdown = true }
            }
            HStack {
                Text(msg).font(.system(size: 11)).foregroundStyle(.white.opacity(0.5))
                Spacer()
                Button { openWindow(id: "about") } label: {
                    Label("About", systemImage: "info.circle").font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.white.opacity(0.7))
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(.white.opacity(0.08), in: Capsule())
                        .overlay(Capsule().stroke(.white.opacity(0.12)))
                }.buttonStyle(.plain).help("About AgentAwake")
            }
        }
        .padding(.horizontal, 24).padding(.top, 8).padding(.bottom, 14)
        .frame(width: 380)
        .background(GlassBackground())
        .overlay {
            if askWork {
                ZStack(alignment: .bottom) {
                    Color.black.opacity(0.5).ignoresSafeArea()
                        .onTapGesture { withAnimation(.spring(response: 0.35)) { askWork = false } }
                        .transition(.opacity)
                    ConfirmPanel(tint: amber,
                                 onConfirm: { startWork() },
                                 onCancel: { withAnimation(.spring(response: 0.35)) { askWork = false } })
                        .padding(14)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .alert("Shut down your Mac?", isPresented: $askShutdown) {
            Button("Cancel", role: .cancel) {}
            Button("Shut Down", role: .destructive) { run("pmset -a disablesleep 0; shutdown -h now", admin: true) }
        } message: { Text("Any running agent tasks will stop.") }
        .preferredColorScheme(.dark)
    }
}

// iOS-style "slide to confirm" track.
struct SlideToConfirm: View {
    let label: String, tint: Color
    let onComplete: () -> Bool
    @State private var x: CGFloat = 0
    @State private var done = false
    @State private var shimmer = false
    private let knob: CGFloat = 46, pad: CGFloat = 4

    var body: some View {
        GeometryReader { geo in
            let maxX = geo.size.width - knob - pad * 2
            let progress = maxX > 0 ? x / maxX : 0
            ZStack(alignment: .leading) {
                Capsule().fill(Color.black.opacity(0.45))
                    .overlay(Capsule().stroke(.white.opacity(0.14)))
                Capsule().fill(tint.opacity(0.35))
                    .frame(width: x + knob + pad * 2)
                Text(label)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .overlay(
                        LinearGradient(colors: [.clear, .white.opacity(0.9), .clear], startPoint: .leading, endPoint: .trailing)
                            .frame(width: 60).offset(x: shimmer ? 110 : -110)
                            .mask(Text(label).font(.system(size: 13.5, weight: .semibold)))
                    )
                    .frame(maxWidth: .infinity)
                    .padding(.leading, knob)
                    .opacity(1 - Double(progress) * 1.6)
                Circle().fill(tint)
                    .overlay(Image(systemName: done ? "checkmark" : "chevron.right.2")
                        .font(.system(size: 16, weight: .bold)).foregroundStyle(.black))
                    .shadow(color: tint.opacity(0.6), radius: 8)
                    .frame(width: knob, height: knob)
                    .offset(x: pad + x)
                    .gesture(DragGesture()
                        .onChanged { g in if !done { x = min(max(0, g.translation.width), maxX) } }
                        .onEnded { _ in
                            if x > maxX * 0.85 {
                                withAnimation(.spring(response: 0.25)) { x = maxX; done = true }
                                NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now)
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                    if !onComplete() { withAnimation(.spring()) { x = 0; done = false } }
                                }
                            } else {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { x = 0 }
                            }
                        })
            }
        }
        .frame(height: knob + pad * 2)
        .onAppear { withAnimation(.linear(duration: 1.8).repeatForever(autoreverses: false)) { shimmer = true } }
    }
}

struct ConfirmPanel: View {
    let tint: Color
    let onConfirm: () -> Bool
    let onCancel: () -> Void
    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "moon.stars.fill").font(.system(size: 26)).foregroundStyle(tint)
            Text("Start Agent Mode?").font(.system(size: 16, weight: .bold))
            Text("Your screen will turn off and your Mac will stay awake, even with the lid closed, so your AI agents can keep working.\n\nWhen you're done, open AgentAwake and choose Back to Normal.")
                .font(.system(size: 12)).foregroundStyle(.white.opacity(0.7))
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            Label(onBattery() ? "You're on battery. Plug in for long runs." : "Tip: keep your Mac on a desk with airflow.",
                  systemImage: onBattery() ? "battery.25" : "lightbulb.fill")
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(onBattery() ? tint : .white.opacity(0.55))
            SlideToConfirm(label: "Slide to start", tint: tint, onComplete: onConfirm)
            Button("Cancel", action: onCancel).buttonStyle(.plain)
                .font(.system(size: 12.5, weight: .medium)).foregroundStyle(.white.opacity(0.6))
                .keyboardShortcut(.cancelAction)
        }
        .foregroundStyle(.white)
        .padding(20)
        .background(Color(red: 0.08, green: 0.07, blue: 0.14).opacity(0.96), in: RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(.white.opacity(0.12)))
        .shadow(color: .black.opacity(0.5), radius: 20, y: 8)
    }
}

let tips: [(icon: String, title: String, detail: String)] = [
    ("bolt.fill", "Plug into power", "Long agent runs drain the battery fast with the lid closed. Stay on the charger when you can."),
    ("wind", "Give it air", "Your Mac stays fully on. Keep it on a desk, never in a bag."),
    ("play.circle.fill", "Start the task first", "Kick off your agent's task, then turn on Agent Mode."),
    ("sun.max.fill", "Come back to normal", "When the work is done, choose Back to Normal so your Mac can sleep again."),
    ("arrow.clockwise", "Restarted?", "Sleep stays off after a restart until you choose Back to Normal."),
    ("power", "Shut down from here", "Shut Down in AgentAwake resets sleep settings for you first.")
]

func onBattery() -> Bool { run("pmset -g batt").out.contains("Battery Power") }

struct TipsView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Tips").font(.system(size: 18, weight: .bold)).frame(maxWidth: .infinity)
            ForEach(tips, id: \.title) { t in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: t.icon).font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color(red: 0.95, green: 0.55, blue: 0.25))
                        .frame(width: 30, height: 30)
                        .background(Color(red: 0.95, green: 0.55, blue: 0.25).opacity(0.15), in: RoundedRectangle(cornerRadius: 8))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(t.title).font(.system(size: 13, weight: .semibold))
                        Text(t.detail).font(.system(size: 11.5)).foregroundStyle(.white.opacity(0.6))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 22).padding(.top, 6).padding(.bottom, 20)
        .frame(width: 340)
        .background(GlassBackground(tint: 0.83))
        .preferredColorScheme(.dark)
    }
}

struct GlassBackground: View {
    var tint = 0.42  // higher = less see-through
    var body: some View {
        ZStack {
            Glass()
            LinearGradient(colors: [Color(red: 0.15, green: 0.12, blue: 0.31),
                                    Color(red: 0.06, green: 0.05, blue: 0.10)],
                           startPoint: .top, endPoint: .bottom).opacity(tint)
        }.ignoresSafeArea()
    }
}

// Developer details shown in About. Empty values are hidden.
enum Developer {
    static let name = "Vignesh Karthick"
    static let role = "UX designer & developer · into AI"
    static let bio = "I design and build simple tools that make working with AI feel effortless."
    static let email = ""
    static let github = "https://github.com/vklabstudio/AgentAwake"
}

struct AboutView: View {
    let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    var body: some View {
        VStack(spacing: 14) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 72, height: 72)
            VStack(spacing: 3) {
                Text("AgentAwake").font(.system(size: 18, weight: .bold))
                Text("Version \(version)").font(.system(size: 11)).foregroundStyle(.white.opacity(0.5))
            }
            VStack(spacing: 4) {
                Text("Made by \(Developer.name)").font(.system(size: 13, weight: .semibold))
                Text(Developer.role).font(.system(size: 11.5)).foregroundStyle(.white.opacity(0.6))
                Text(Developer.bio).font(.system(size: 11.5)).foregroundStyle(.white.opacity(0.6))
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true).padding(.top, 4)
            }
            .padding(14).frame(maxWidth: .infinity)
            .background(Color.black.opacity(0.42), in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(.white.opacity(0.14)))
            HStack(spacing: 10) {
                if !Developer.email.isEmpty, let u = URL(string: "mailto:\(Developer.email)?subject=AgentAwake") {
                    Link(destination: u) { Label("Email me", systemImage: "envelope.fill") }
                }
                if !Developer.github.isEmpty, let u = URL(string: Developer.github) {
                    Link(destination: u) { Label("GitHub", systemImage: "chevron.left.forwardslash.chevron.right") }
                }
            }
            .font(.system(size: 12, weight: .medium)).buttonStyle(.bordered).controlSize(.large)
            Text("Free and open source · MIT License").font(.system(size: 10.5)).foregroundStyle(.white.opacity(0.4))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 22).padding(.top, 6).padding(.bottom, 18)
        .frame(width: 300)
        .background(GlassBackground(tint: 0.83))  // 70% less see-through than main window
        .preferredColorScheme(.dark)
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ s: NSApplication) -> Bool { true }
}

struct AboutMenuItem: View {
    @Environment(\.openWindow) private var openWindow
    var body: some View { Button("About AgentAwake") { openWindow(id: "about") } }
}

struct TipsMenuItems: View {
    @Environment(\.openWindow) private var openWindow
    var body: some View {
        Button("Show Tips") { openWindow(id: "tips") }.keyboardShortcut("t")
        Divider()
        Text("AgentAwake \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")")
    }
}

@main
struct AgentAwakeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    var body: some Scene {
        Window("AgentAwake", id: "main") { ContentView() }
            .windowStyle(.hiddenTitleBar)
            .windowResizability(.contentSize)
            .commands {
                CommandGroup(replacing: .appInfo) { AboutMenuItem() }
                CommandMenu("Tips") { TipsMenuItems() }
            }
        Window("Tips", id: "tips") { TipsView() }
            .windowStyle(.hiddenTitleBar)
            .windowResizability(.contentSize)
        Window("About AgentAwake", id: "about") { AboutView() }
            .windowStyle(.hiddenTitleBar)
            .windowResizability(.contentSize)
    }
}
