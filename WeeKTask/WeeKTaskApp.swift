import SwiftUI
import UserNotifications

// MARK: - 1. データモデル
struct TaskItem: Identifiable, Codable {
    let id: UUID
    var name: String         // タスク名
    var weekday: Int         // 曜日 (1=日曜, 2=月曜, ..., 7=土曜)
    var time: Date           // リマインド時刻
    var isEnabled: Bool      // 有効/無効
    
    // 新規作成用のイニシャライザ
    init(name: String, weekday: Int, time: Date, isEnabled: Bool = true) {
        self.id = UUID()
        self.name = name
        self.weekday = weekday
        self.time = time
        self.isEnabled = isEnabled
    }
    
    // 編集（更新）用のイニシャライザ
    init(id: UUID, name: String, weekday: Int, time: Date, isEnabled: Bool) {
        self.id = id
        self.name = name
        self.weekday = weekday
        self.time = time
        self.isEnabled = isEnabled
    }
    
    var weekdayName: String {
        switch weekday {
        case 1: return "日曜日"
        case 2: return "月曜日"
        case 3: return "火曜日"
        case 4: return "水曜日"
        case 5: return "木曜日"
        case 6: return "金曜日"
        case 7: return "土曜日"
        default: return "不明"
        }
    }
}

// MARK: - 2. 通知管理クラス
class NotificationManager: ObservableObject {
    func requestAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { success, error in
            if success {
                print("通知の許可が与えられました。")
            } else if let error = error {
                print("通知の許可エラー: \(error.localizedDescription)")
            }
        }
    }

    func scheduleNotification(task: TaskItem) {
        cancelNotification(id: task.id)
        guard task.isEnabled else { return }

        let content = UNMutableNotificationContent()
        content.title = "リマインドだよ！"
        content.body = task.name
        content.sound = .default

        let calendar = Calendar.current
        var dateComponents = calendar.dateComponents([.hour, .minute], from: task.time)
        dateComponents.weekday = task.weekday

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: task.id.uuidString, content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(request) { (error) in
            if let error = error {
                print("通知のスケジュールエラー: \(error.localizedDescription)")
            } else {
                print("通知をスケジュールしました: \(task.name)")
            }
        }
    }
    
    func cancelNotification(id: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id.uuidString])
    }
}

// MARK: - 3. データストア
class TaskStore: ObservableObject {
    @Published var tasks: [TaskItem] = [] {
        didSet { saveTasks() }
    }
    
    private let tasksKey = "WeekTaskRemaind_Tasks"
    private let manager = NotificationManager()

    init() {
        manager.requestAuthorization()
        loadTasks()
    }
    
    private func loadTasks() {
        if let savedData = UserDefaults.standard.data(forKey: tasksKey),
           let decodedTasks = try? JSONDecoder().decode([TaskItem].self, from: savedData) {
            self.tasks = decodedTasks
        }
        updateAllNotifications()
    }
    
    private func saveTasks() {
        if let encodedData = try? JSONEncoder().encode(tasks) {
            UserDefaults.standard.set(encodedData, forKey: tasksKey)
        }
    }
    
    func updateAllNotifications() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        tasks.filter { $0.isEnabled }.forEach { manager.scheduleNotification(task: $0) }
    }

    // タスクの追加または更新
    func saveTask(_ task: TaskItem) {
        if let index = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[index] = task // 更新
        } else {
            tasks.append(task)  // 新規追加
        }
        manager.scheduleNotification(task: task)
    }
    
    func toggleTask(task: TaskItem) {
        if let index = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[index].isEnabled.toggle()
            if tasks[index].isEnabled {
                manager.scheduleNotification(task: tasks[index])
            } else {
                manager.cancelNotification(id: tasks[index].id)
            }
        }
    }
    
    func deleteTask(offsets: IndexSet) {
        offsets.forEach { manager.cancelNotification(id: tasks[$0].id) }
        tasks.remove(atOffsets: offsets)
    }
}

// MARK: - 4. タスク入力・編集ビュー
struct TaskFormView: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var store: TaskStore
    
    // 編集対象のタスク（新規作成時はnil）
    var taskToEdit: TaskItem?
    
    @State private var taskName: String = ""
    @State private var selectedWeekday: Int = 2
    @State private var selectedTime: Date = Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: Date()) ?? Date()
    
    let weekdays = [
        (2, "月曜日"), (3, "火曜日"), (4, "水曜日"), (5, "木曜日"),
        (6, "金曜日"), (7, "土曜日"), (1, "日曜日")
    ]
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("タスク名")) {
                    TextField("例: 週報作成・提出", text: $taskName)
                }
                
                Section(header: Text("リマインド設定")) {
                    Picker("曜日", selection: $selectedWeekday) {
                        ForEach(weekdays, id: \.0) { day in
                            Text(day.1).tag(day.0)
                        }
                    }
                    DatePicker("時刻", selection: $selectedTime, displayedComponents: .hourAndMinute)
                }
                
                Button {
                    let task: TaskItem
                    if let existing = taskToEdit {
                        // 編集の場合
                        task = TaskItem(id: existing.id, name: taskName, weekday: selectedWeekday, time: selectedTime, isEnabled: existing.isEnabled)
                    } else {
                        // 新規作成の場合
                        task = TaskItem(name: taskName, weekday: selectedWeekday, time: selectedTime)
                    }
                    store.saveTask(task)
                    dismiss()
                } label: {
                    Text(taskToEdit == nil ? "タスクを保存" : "変更を保存")
                        .frame(maxWidth: .infinity)
                }
                .disabled(taskName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .buttonStyle(.borderedProminent)
            }
            .navigationTitle(taskToEdit == nil ? "新しいタスク" : "タスクの編集")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("キャンセル") { dismiss() }
                }
            }
            .onAppear {
                // 編集モードの場合は初期値をセット
                if let task = taskToEdit {
                    taskName = task.name
                    selectedWeekday = task.weekday
                    selectedTime = task.time
                }
            }
        }
    }
}

// MARK: - 5. メインビュー
struct ContentView: View {
    @StateObject var store = TaskStore()
    @State private var isShowingForm = false
    @State private var selectedTask: TaskItem?
    
    var body: some View {
        NavigationView {
            List {
                if store.tasks.isEmpty {
                    VStack(alignment: .center, spacing: 10) {
                        Image(systemName: "checklist.checked")
                            .font(.system(size: 40))
                            .padding(.top, 40)
                            .foregroundColor(.gray.opacity(0.6))
                        Text("タスクがありません")
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .listRowSeparator(.hidden)
                }
                
                ForEach(store.tasks) { task in
                    // タップで編集モードに入るためのボタン構造
                    Button {
                        selectedTask = task
                        isShowingForm = true
                    } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(task.name)
                                    .font(.headline)
                                    .foregroundColor(.primary)
                                Text("\(task.weekdayName) \(formattedTime(task.time))")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Toggle("", isOn: Binding(
                                get: { task.isEnabled },
                                set: { _ in store.toggleTask(task: task) }
                            ))
                            .labelsHidden()
                            .tint(.yellow)
                            // トグル部分だけタップを独立させる（行全体のタップと干渉しないように）
                            .onTapGesture {}
                        }
                    }
                    .buttonStyle(.plain) // ボタン風のハイライトを無効化
                    .padding(.vertical, 4)
                }
                .onDelete(perform: store.deleteTask)
            }
            .navigationTitle("HOME")
            .listStyle(.insetGrouped)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) { EditButton() }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        selectedTask = nil // 新規作成
                        isShowingForm = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .foregroundColor(.yellow)
                    }
                }
            }
            .sheet(isPresented: $isShowingForm) {
                TaskFormView(store: store, taskToEdit: selectedTask)
            }
        }
    }
    
    private func formattedTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
}
