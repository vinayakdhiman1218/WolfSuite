import SwiftUI
import AppKit

@MainActor
final class NotchIslandController: ObservableObject {
    @Published var isVisible: Bool = false
    @Published var isExpanded: Bool = false

    private var panel: NSPanel?
    private weak var monitor: SystemMonitor?
    private weak var notesTimer: NotesTimerManager?

    func configure(monitor: SystemMonitor, notesTimer: NotesTimerManager) {
        self.monitor = monitor
        self.notesTimer = notesTimer
    }

    func toggle() {
        if isVisible {
            hide()
        } else {
            show()
        }
    }

    func show() {
        guard let monitor, let notesTimer else { return }
        if panel == nil {
            let content = NotchIslandView(
                controller: self,
                monitor: monitor,
                notesTimer: notesTimer
            )
            let hosting = NSHostingView(rootView: content)
            let newPanel = NSPanel(
                contentRect: NSRect(x: 0, y: 0, width: 220, height: 34),
                styleMask: [.borderless, .nonactivatingPanel],
                backing: .buffered,
                defer: false
            )
            newPanel.isFloatingPanel = true
            newPanel.level = .statusBar
            newPanel.backgroundColor = .clear
            newPanel.isOpaque = false
            newPanel.hasShadow = true
            newPanel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            newPanel.contentView = hosting
            panel = newPanel
        }
        updateFrame(expanded: isExpanded)
        panel?.orderFrontRegardless()
        isVisible = true
    }

    func hide() {
        panel?.orderOut(nil)
        isVisible = false
    }

    func toggleExpanded() {
        isExpanded.toggle()
        updateFrame(expanded: isExpanded)
    }

    private func updateFrame(expanded: Bool) {
        guard let panel, let screen = NSScreen.main else { return }
        let width: CGFloat = expanded ? 340 : 210
        let height: CGFloat = expanded ? 185 : 34
        let x = screen.frame.midX - (width / 2)
        let y = screen.frame.maxY - height - 4
        panel.setFrame(NSRect(x: x, y: y, width: width, height: height), display: true, animate: true)
    }
}

struct NotchIslandView: View {
    @ObservedObject var controller: NotchIslandController
    @ObservedObject var monitor: SystemMonitor
    @ObservedObject var notesTimer: NotesTimerManager

    var body: some View {
        VStack(spacing: 10) {
            // Compact pill header
            HStack(spacing: 10) {
                Circle()
                    .fill(monitor.keepAwake ? Color.orange : Color.green)
                    .frame(width: 7, height: 7)

                Text(notesTimer.isTimerRunning ? notesTimer.formattedTime : "WolfSuite")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)

                Spacer()

                Text("\(Int(monitor.cpuUsage))%")
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundColor(.white.opacity(0.85))
            }
            .padding(.horizontal, 12)
            .frame(height: 30)
            .contentShape(Rectangle())
            .onTapGesture {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                    controller.toggleExpanded()
                }
            }

            if controller.isExpanded {
                Divider().overlay(Color.white.opacity(0.15))

                // Timer controls
                HStack {
                    Text(notesTimer.formattedTime)
                        .font(.system(size: 22, weight: .bold, design: .monospaced))
                        .foregroundColor(.white)
                    Spacer()
                    Button(notesTimer.isTimerRunning ? "Pause" : "Start") {
                        notesTimer.toggleTimer()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)

                    Button("Reset") {
                        notesTimer.resetTimer()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
                .padding(.horizontal, 12)

                // Quick note preview
                TextField("Quick note...", text: $notesTimer.quickNote)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12))
                    .foregroundColor(.white)
                    .padding(8)
                    .background(Color.white.opacity(0.12))
                    .cornerRadius(8)
                    .padding(.horizontal, 12)

                // Bottom quick bar
                HStack {
                    Toggle("Keep Awake", isOn: $monitor.keepAwake)
                        .toggleStyle(.switch)
                        .controlSize(.mini)
                        .foregroundColor(.white.opacity(0.9))
                    Spacer()
                    Text("🔋 \(monitor.batteryPercent)%")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.85))
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 10)
            }
        }
        .background(Color.black.opacity(0.92))
        .clipShape(RoundedRectangle(cornerRadius: controller.isExpanded ? 20 : 17, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: controller.isExpanded ? 20 : 17, style: .continuous)
                .stroke(Color.white.opacity(0.14), lineWidth: 1)
        )
    }
}
