import SwiftUI
import UserNotifications

// MARK: - 0. 多言語対応
enum AppLanguage: String, CaseIterable, Identifiable {
    case japanese = "ja"
    case english = "en"
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .japanese: return "日本語"
        case .english: return "English"
        }
    }
}

struct AppTexts {
    static func taskNamePlaceholder(for language: AppLanguage) -> String {
        switch language {
        case .japanese: return "例: 週報作成・提出"
        case .english: return "e.g. Prepare and submit weekly report"
        }
    }
    
    static func taskNameSection(for language: AppLanguage) -> String {
        switch language {
        case .japanese: return "タスク名"
        case .english: return "Task Name"
        }
    }
    
    static func reminderSection(for language: AppLanguage) -> String {
        switch language {
        case .japanese: return "リマインド設定"
        case .english: return "Reminder Settings"
        }
    }
    
    static func weekdayLabel(for language: AppLanguage) -> String {
        switch language {
        case .japanese: return "曜日"
        case .english: return "Day"
        }
    }
    
    static func timeLabel(for language: AppLanguage) -> String {
        switch language {
        case .japanese: return "時刻"
        case .english: return "Time"
        }
    }
    
    static func saveTask(for language: AppLanguage, isEditing: Bool) -> String {
        switch language {
        case .japanese: return isEditing ? "変更を保存" : "タスクを保存"
        case .english: return isEditing ? "Save Changes" : "Save Task"
        }
    }
    
    static func cancel(for language: AppLanguage) -> String {
        switch language {
        case .japanese: return "キャンセル"
        case .english: return "Cancel"
        }
    }
    
    static func newTaskTitle(for language: AppLanguage) -> String {
        switch language {
        case .japanese: return "新しいタスク"
        case .english: return "New Task"
        }
    }
    
    static func editTaskTitle(for language: AppLanguage) -> String {
        switch language {
        case .japanese: return "タスクの編集"
        case .english: return "Edit Task"
        }
    }
    
    static func noTasks(for language: AppLanguage) -> String {
        switch language {
        case .japanese: return "タスクがありません"
        case .english: return "No tasks yet"
        }
    }
    
    static func homeTitle(for language: AppLanguage) -> String {
        switch language {
        case .japanese: return "HOME"
        case .english: return "Home"
        }
    }
    
    static func settingsTitle(for language: AppLanguage) -> String {
        switch language {
        case .japanese: return "設定"
        case .english: return "Settings"
        }
    }
    
    static func languageSettingTitle(for language: AppLanguage) -> String {
        switch language {
        case .japanese: return "言語設定切り替え"
        case .english: return "Language"
        }
    }
    
    static func creditsTitle(for language: AppLanguage) -> String {
        switch language {
        case .japanese: return "クレジット"
        case .english: return "Credits"
        }
    }
    
    static func creditsText(for language: AppLanguage) -> String {
        switch language {
        case .japanese: return "不具合等はこちらまで -> VNMWNA : nl7euhifh@mozmail.com"
        case .english: return "Please contact this address if you encounter any problems -> VNMWNA : nl7euhifh@mozmail.com"
        }
    }
    
    static func reminderNotificationTitle(for language: AppLanguage) -> String {
        switch language {
        case .japanese: return "リマインドだよ！"
        case .english: return "Reminder!"
        }
    }
}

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
    
    func weekdayName(for language: AppLanguage) -> String {
        switch weekday {
        case 1:
            switch language {
            case .japanese: return "日曜日"
            case .english: return "Sunday"
            }
        case 2:
            switch language {
            case .japanese: return "月曜日"
            case .english: return "Monday"
            }
        case 3:
            switch language {
            case .japanese: return "火曜日"
            case .english: return "Tuesday"
            }
        case 4:
            switch language {
            case .japanese: return "水曜日"
            case .english: return "Wednesday"
            }
        case 5:
            switch language {
            case .japanese: return "木曜日"
            case .english: return "Thursday"
            }
        case 6:
            switch language {
            case .japanese: return "金曜日"
            case .english: return "Friday"
            }
        case 7:
            switch language {
            case .japanese: return "土曜日"
            case .english: return "Saturday"
            }
        default:
            switch language {
            case .japanese: return "不明"
            case .english: return "Unknown"
            }
        }
    }
}

// MARK: - 2. 通知管理クラス
class NotificationManager: ObservableObject {
    private func currentLanguage() -> AppLanguage {
        AppLanguage(rawValue: UserDefaults.standard.string(forKey: "preferredLanguage") ?? AppLanguage.japanese.rawValue) ?? .japanese
    }
    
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
        content.title = AppTexts.reminderNotificationTitle(for: currentLanguage())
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
    @AppStorage("preferredLanguage") private var preferredLanguage = AppLanguage.japanese.rawValue
    
    // 編集対象のタスク（新規作成時はnil）
    var taskToEdit: TaskItem?
    
    @State private var taskName: String = ""
    @State private var selectedWeekday: Int = 2
    @State private var selectedTime: Date = Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: Date()) ?? Date()
    
    private var language: AppLanguage {
        AppLanguage(rawValue: preferredLanguage) ?? .japanese
    }
    
    private var weekdays: [(Int, String)] {
        switch language {
        case .japanese:
            return [
                (2, "月曜日"), (3, "火曜日"), (4, "水曜日"), (5, "木曜日"),
                (6, "金曜日"), (7, "土曜日"), (1, "日曜日")
            ]
        case .english:
            return [
                (2, "Monday"), (3, "Tuesday"), (4, "Wednesday"), (5, "Thursday"),
                (6, "Friday"), (7, "Saturday"), (1, "Sunday")
            ]
        }
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text(AppTexts.taskNameSection(for: language))) {
                    TextField(AppTexts.taskNamePlaceholder(for: language), text: $taskName)
                }
                
                Section(header: Text(AppTexts.reminderSection(for: language))) {
                    Picker(AppTexts.weekdayLabel(for: language), selection: $selectedWeekday) {
                        ForEach(weekdays, id: \.0) { day in
                            Text(day.1).tag(day.0)
                        }
                    }
                    DatePicker(AppTexts.timeLabel(for: language), selection: $selectedTime, displayedComponents: .hourAndMinute)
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
                    Text(AppTexts.saveTask(for: language, isEditing: taskToEdit != nil))
                        .frame(maxWidth: .infinity)
                }
                .disabled(taskName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .buttonStyle(.borderedProminent)
            }
            .navigationTitle(taskToEdit == nil ? AppTexts.newTaskTitle(for: language) : AppTexts.editTaskTitle(for: language))
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(AppTexts.cancel(for: language)) { dismiss() }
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

// MARK: - 5. 設定ビュー
struct SettingsView: View {
    @Environment(\.dismiss) var dismiss
    @Binding var preferredLanguage: String
    
    private var language: AppLanguage {
        AppLanguage(rawValue: preferredLanguage) ?? .japanese
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text(AppTexts.languageSettingTitle(for: language))) {
                    Picker(AppTexts.languageSettingTitle(for: language), selection: $preferredLanguage) {
                        ForEach(AppLanguage.allCases) { item in
                            Text(item.displayName).tag(item.rawValue)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                
                Section(header: Text(AppTexts.creditsTitle(for: language))) {
                    Text(AppTexts.creditsText(for: language))
                        .textSelection(.enabled)
                }
            }
            .navigationTitle(AppTexts.settingsTitle(for: language))
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(AppTexts.cancel(for: language)) { dismiss() }
                }
            }
        }
    }
}

// MARK: - 6. メインビュー
struct ContentView: View {
    @StateObject var store = TaskStore()
    @State private var selectedTask: TaskItem?
    @AppStorage("preferredLanguage") private var preferredLanguage = AppLanguage.japanese.rawValue
    @State private var activeSheet: ActiveSheet?
    
    private var language: AppLanguage {
        AppLanguage(rawValue: preferredLanguage) ?? .japanese
    }
    
    private enum ActiveSheet: Identifiable {
        case settings
        case taskForm
        
        var id: String {
            switch self {
            case .settings: return "settings"
            case .taskForm: return "taskForm"
            }
        }
    }
    
    var body: some View {
        NavigationView {
            List {
                if store.tasks.isEmpty {
                    VStack(alignment: .center, spacing: 10) {
                        Image(systemName: "checklist.checked")
                            .font(.system(size: 40))
                            .padding(.top, 40)
                            .foregroundColor(.gray.opacity(0.6))
                        Text(AppTexts.noTasks(for: language))
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .listRowSeparator(.hidden)
                }
                
                ForEach(store.tasks) { task in
                    // タップで編集モードに入るためのボタン構造
                    Button {
                        selectedTask = task
                        activeSheet = .taskForm
                    } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(task.name)
                                    .font(.headline)
                                    .foregroundColor(.primary)
                                Text("\(task.weekdayName(for: language)) \(formattedTime(task.time))")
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
            .navigationTitle(AppTexts.homeTitle(for: language))
            .listStyle(.insetGrouped)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) { EditButton() }
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button {
                        activeSheet = .settings
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.title2)
                            .foregroundColor(.secondary)
                    }
                    
                    Button {
                        selectedTask = nil // 新規作成
                        activeSheet = .taskForm
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .foregroundColor(.yellow)
                    }
                }
            }
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .settings:
                    SettingsView(preferredLanguage: $preferredLanguage)
                case .taskForm:
                    TaskFormView(store: store, taskToEdit: selectedTask)
                }
            }
            .onChange(of: preferredLanguage) { _, _ in
                store.updateAllNotifications()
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
