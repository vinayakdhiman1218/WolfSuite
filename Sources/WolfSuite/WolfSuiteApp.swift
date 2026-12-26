import SwiftUI

@main
struct WolfSuiteApp: App {
    @StateObject private var monitor = SystemMonitor()
    @StateObject private var clipboard = ClipboardManager()
    @StateObject private var tiler = WindowTiler()
    @StateObject private var notesTimer = NotesTimerManager()
    @StateObject private var island = NotchIslandController()

    var body: some Scene {
        MenuBarExtra {
            DashboardView(
                monitor: monitor,
                clipboard: clipboard,
                tiler: tiler,
                notesTimer: notesTimer,
                island: island
            )
            .onAppear {
                island.configure(monitor: monitor, notesTimer: notesTimer)
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "sparkles")
                Text("\(Int(monitor.cpuUsage))%")
                    .font(.system(size: 11, design: .monospaced))
            }
        }
        .menuBarExtraStyle(.window)
    }
}
