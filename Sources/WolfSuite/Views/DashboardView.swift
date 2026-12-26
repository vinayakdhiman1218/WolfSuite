import SwiftUI
import AppKit

enum SuiteTab: String, CaseIterable, Identifiable {
    case monitor = "Monitor"
    case clipboard = "Clipboard"
    case tiles = "Tiles"
    case notes = "Notes & Timer"

    var id: String { rawValue }
    var icon: String {
        switch self {
        case .monitor: return "gauge.with.dots.needle.67percent"
        case .clipboard: return "doc.on.clipboard"
        case .tiles: return "rectangle.split.2x2"
        case .notes: return "note.text"
        }
    }
}

struct DashboardView: View {
    @ObservedObject var monitor: SystemMonitor
    @ObservedObject var clipboard: ClipboardManager
    @ObservedObject var tiler: WindowTiler
    @ObservedObject var notesTimer: NotesTimerManager
    @ObservedObject var island: NotchIslandController

    @State private var selectedTab: SuiteTab = .monitor
    @State private var newTodoText: String = ""

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Label("WolfSuite", systemImage: "sparkles")
                    .font(.headline)
                Spacer()
                Button {
                    island.toggle()
                } label: {
                    Label(island.isVisible ? "Hide Island" : "Notch Island", systemImage: "capsule.tophalf.filled")
                }
                .controlSize(.small)
                .buttonStyle(.bordered)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)

            Picker("", selection: $selectedTab) {
                ForEach(SuiteTab.allCases) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 12)
            .padding(.bottom, 10)

            Divider()

            ScrollView {
                Group {
                    switch selectedTab {
                    case .monitor:
                        monitorSection
                    case .clipboard:
                        clipboardSection
                    case .tiles:
                        tilesSection
                    case .notes:
                        notesSection
                    }
                }
                .padding(12)
            }

            Divider()

            HStack {
                Toggle("Keep Awake", isOn: $monitor.keepAwake)
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                Spacer()
                Button("Quit") {
                    NSApp.terminate(nil)
                }
                .controlSize(.small)
                .buttonStyle(.plain)
                .foregroundColor(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
        .frame(width: 380, height: 460)
    }

    private var monitorSection: some View {
        VStack(spacing: 10) {
            MetricCard(title: "CPU Usage", value: String(format: "%.1f%%", monitor.cpuUsage), progress: monitor.cpuUsage / 100.0, icon: "cpu")
            MetricCard(
                title: "Memory",
                value: String(format: "%.1f / %.0f GB", monitor.memoryUsedGB, monitor.memoryTotalGB),
                progress: monitor.memoryTotalGB > 0 ? monitor.memoryUsedGB / monitor.memoryTotalGB : 0,
                icon: "memorychip"
            )
            MetricCard(
                title: "Disk Free",
                value: String(format: "%.1f / %.0f GB", monitor.diskFreeGB, monitor.diskTotalGB),
                progress: monitor.diskTotalGB > 0 ? (monitor.diskTotalGB - monitor.diskFreeGB) / monitor.diskTotalGB : 0,
                icon: "internaldrive"
            )
            MetricCard(
                title: monitor.isCharging ? "Battery (Charging)" : "Battery",
                value: "\(monitor.batteryPercent)%",
                progress: Double(monitor.batteryPercent) / 100.0,
                icon: monitor.isCharging ? "battery.100.bolt" : "battery.75"
            )
        }
    }

    private var clipboardSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                TextField("Search clipboard...", text: $clipboard.searchQuery)
                    .textFieldStyle(.roundedBorder)
                Button("Clear") {
                    clipboard.clearUnpinned()
                }
                .controlSize(.small)
            }

            if clipboard.filteredItems.isEmpty {
                Text("No clipboard history yet. Copy any text to see it here.")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.vertical, 20)
                    .frame(maxWidth: .infinity)
            } else {
                ForEach(clipboard.filteredItems) { item in
                    HStack(alignment: .top, spacing: 8) {
                        Button {
                            clipboard.copyBack(item)
                        } label: {
                            Text(item.text)
                                .lineLimit(2)
                                .font(.system(size: 12))
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .buttonStyle(.plain)

                        Button {
                            clipboard.togglePin(item)
                        } label: {
                            Image(systemName: item.isPinned ? "pin.fill" : "pin")
                                .foregroundColor(item.isPinned ? .orange : .secondary)
                        }
                        .buttonStyle(.plain)

                        Button {
                            clipboard.delete(item)
                        } label: {
                            Image(systemName: "trash")
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(8)
                    .background(Color(nsColor: .controlBackgroundColor))
                    .cornerRadius(8)
                }
            }
        }
    }

    private var tilesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !tiler.hasAccessibilityPermission {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    Text("Accessibility permission needed to move windows.")
                        .font(.caption)
                    Spacer()
                    Button("Grant") {
                        tiler.checkPermission(prompt: true)
                    }
                    .controlSize(.small)
                }
                .padding(8)
                .background(Color.orange.opacity(0.15))
                .cornerRadius(8)
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(TilePosition.allCases) { pos in
                    Button {
                        tiler.snapFocusedWindow(to: pos)
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: pos.symbol)
                                .font(.title2)
                            Text(pos.rawValue)
                                .font(.caption.bold())
                            Text(pos.shortcutHint)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color(nsColor: .controlBackgroundColor))
                        .cornerRadius(10)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Focus timer
            HStack {
                Text(notesTimer.formattedTime)
                    .font(.system(size: 28, weight: .bold, design: .monospaced))
                Spacer()
                Button(notesTimer.isTimerRunning ? "Pause" : "Start") {
                    notesTimer.toggleTimer()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                Button("25m") {
                    notesTimer.resetTimer(minutes: 25)
                }
                .controlSize(.small)
                Button("5m") {
                    notesTimer.resetTimer(minutes: 5)
                }
                .controlSize(.small)
            }
            .padding(10)
            .background(Color(nsColor: .controlBackgroundColor))
            .cornerRadius(10)

            // Quick note
            Text("Quick Note")
                .font(.caption.bold())
                .foregroundColor(.secondary)
            TextEditor(text: $notesTimer.quickNote)
                .font(.system(size: 12))
                .frame(height: 80)
                .padding(4)
                .background(Color(nsColor: .controlBackgroundColor))
                .cornerRadius(8)

            // To-Dos
            Text("To-Dos")
                .font(.caption.bold())
                .foregroundColor(.secondary)
            HStack {
                TextField("Add a task...", text: $newTodoText)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit {
                        notesTimer.addTodo(newTodoText)
                        newTodoText = ""
                    }
                Button("Add") {
                    notesTimer.addTodo(newTodoText)
                    newTodoText = ""
                }
                .controlSize(.small)
            }

            ForEach(notesTimer.todos) { todo in
                HStack {
                    Button {
                        notesTimer.toggleTodo(todo.id)
                    } label: {
                        Image(systemName: todo.isDone ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(todo.isDone ? .green : .secondary)
                    }
                    .buttonStyle(.plain)

                    Text(todo.title)
                        .strikethrough(todo.isDone)
                        .font(.system(size: 12))
                    Spacer()
                    Button {
                        notesTimer.removeTodo(todo.id)
                    } label: {
                        Image(systemName: "xmark")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.vertical, 2)
            }
        }
    }
}

private struct MetricCard: View {
    let title: String
    let value: String
    let progress: Double
    let icon: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label(title, systemImage: icon)
                    .font(.caption.bold())
                Spacer()
                Text(value)
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
            }
            ProgressView(value: min(max(progress, 0), 1))
        }
        .padding(10)
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(10)
    }
}
