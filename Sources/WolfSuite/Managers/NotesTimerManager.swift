import Foundation
import Combine

struct TodoItem: Identifiable, Codable {
    let id: UUID
    var title: String
    var isDone: Bool

    init(id: UUID = UUID(), title: String, isDone: Bool = false) {
        self.id = id
        self.title = title
        self.isDone = isDone
    }
}

@MainActor
final class NotesTimerManager: ObservableObject {
    @Published var quickNote: String = "" {
        didSet { UserDefaults.standard.set(quickNote, forKey: noteKey) }
    }
    @Published var todos: [TodoItem] = [] {
        didSet { saveTodos() }
    }

    // Focus Timer
    @Published var remainingSeconds: Int = 25 * 60
    @Published var isTimerRunning: Bool = false
    @Published var selectedMinutes: Int = 25

    private var timer: Timer?
    private let noteKey = "wolfsuite_quick_note"
    private let todosKey = "wolfsuite_todos"

    init() {
        quickNote = UserDefaults.standard.string(forKey: noteKey) ?? ""
        loadTodos()
    }

    deinit {
        timer?.invalidate()
    }

    var formattedTime: String {
        let mins = remainingSeconds / 60
        let secs = remainingSeconds % 60
        return String(format: "%02d:%02d", mins, secs)
    }

    func toggleTimer() {
        if isTimerRunning {
            timer?.invalidate()
            timer = nil
            isTimerRunning = false
        } else {
            if remainingSeconds <= 0 {
                remainingSeconds = selectedMinutes * 60
            }
            isTimerRunning = true
            timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
                Task { @MainActor in
                    guard let self else { return }
                    if self.remainingSeconds > 0 {
                        self.remainingSeconds -= 1
                    } else {
                        self.toggleTimer()
                    }
                }
            }
        }
    }

    func resetTimer(minutes: Int? = nil) {
        timer?.invalidate()
        timer = nil
        isTimerRunning = false
        if let minutes {
            selectedMinutes = minutes
        }
        remainingSeconds = selectedMinutes * 60
    }

    func addTodo(_ title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        todos.insert(TodoItem(title: trimmed), at: 0)
    }

    func toggleTodo(_ id: UUID) {
        guard let idx = todos.firstIndex(where: { $0.id == id }) else { return }
        todos[idx].isDone.toggle()
    }

    func removeTodo(_ id: UUID) {
        todos.removeAll { $0.id == id }
    }

    private func saveTodos() {
        if let data = try? JSONEncoder().encode(todos) {
            UserDefaults.standard.set(data, forKey: todosKey)
        }
    }

    private func loadTodos() {
        guard let data = UserDefaults.standard.data(forKey: todosKey),
              let saved = try? JSONDecoder().decode([TodoItem].self, from: data) else { return }
        todos = saved
    }
}
