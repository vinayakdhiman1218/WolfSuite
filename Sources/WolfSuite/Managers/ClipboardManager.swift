import Foundation
import AppKit
import Combine

struct ClipboardItem: Identifiable, Codable, Equatable {
    let id: UUID
    let text: String
    let date: Date
    var isPinned: Bool

    init(id: UUID = UUID(), text: String, date: Date = Date(), isPinned: Bool = false) {
        self.id = id
        self.text = text
        self.date = date
        self.isPinned = isPinned
    }
}

@MainActor
final class ClipboardManager: ObservableObject {
    @Published var items: [ClipboardItem] = []
    @Published var searchQuery: String = ""

    private var timer: Timer?
    private var lastChangeCount: Int
    private let pasteboard = NSPasteboard.general
    private let storageKey = "wolfsuite_clipboard_history"
    private let maxItems = 100

    init() {
        lastChangeCount = pasteboard.changeCount
        load()
        timer = Timer.scheduledTimer(withTimeInterval: 0.75, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.checkPasteboard()
            }
        }
    }

    deinit {
        timer?.invalidate()
    }

    var filteredItems: [ClipboardItem] {
        let sorted = items.sorted { lhs, rhs in
            if lhs.isPinned != rhs.isPinned { return lhs.isPinned }
            return lhs.date > rhs.date
        }
        guard !searchQuery.trimmingCharacters(in: .whitespaces).isEmpty else {
            return sorted
        }
        return sorted.filter { $0.text.localizedCaseInsensitiveContains(searchQuery) }
    }

    func checkPasteboard() {
        guard pasteboard.changeCount != lastChangeCount else { return }
        lastChangeCount = pasteboard.changeCount
        guard let text = pasteboard.string(forType: .string)?.trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty else { return }

        if let existingIndex = items.firstIndex(where: { $0.text == text }) {
            let pinned = items[existingIndex].isPinned
            items.remove(at: existingIndex)
            items.insert(ClipboardItem(text: text, date: Date(), isPinned: pinned), at: 0)
        } else {
            items.insert(ClipboardItem(text: text), at: 0)
            if items.count > maxItems {
                if let unpinnedIdx = items.lastIndex(where: { !$0.isPinned }) {
                    items.remove(at: unpinnedIdx)
                }
            }
        }
        save()
    }

    func copyBack(_ item: ClipboardItem) {
        pasteboard.clearContents()
        pasteboard.setString(item.text, forType: .string)
        lastChangeCount = pasteboard.changeCount
    }

    func togglePin(_ item: ClipboardItem) {
        guard let idx = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[idx].isPinned.toggle()
        save()
    }

    func delete(_ item: ClipboardItem) {
        items.removeAll { $0.id == item.id }
        save()
    }

    func clearUnpinned() {
        items.removeAll { !$0.isPinned }
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let saved = try? JSONDecoder().decode([ClipboardItem].self, from: data) else { return }
        items = saved
    }
}
