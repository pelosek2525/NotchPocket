import SwiftUI
import NotchPocketCore

struct TasksToolView: View {
    @Bindable var appState: AppState
    @State private var draft = ""
    @State private var selectedFilter = 0 // 0 = All, 1 = To do, 2 = Done

    private var filtered: [TaskItem] {
        switch selectedFilter {
        case 1: return appState.tasks.items.filter { !$0.isDone }
        case 2: return appState.tasks.items.filter { $0.isDone }
        default: return appState.tasks.items
        }
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text("Tasks")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                Picker("", selection: $selectedFilter) {
                    Text("All").tag(0)
                    Text("To do \(appState.tasks.todoCount)").tag(1)
                    Text("Done \(appState.tasks.doneCount)").tag(2)
                }
                .pickerStyle(.segmented)
                .frame(width: 210)
                if appState.tasks.doneCount > 0 {
                    Button("Clear done") {
                        appState.tasks.clearDone()
                    }
                    .font(.system(size: 10.5))
                    .foregroundStyle(NotchTheme.tertiaryText)
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 8) {
                TextField("New task…", text: $draft)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12.5))
                    .foregroundStyle(.white)
                    .onTapGesture { appState.onRequestFocus?() }
                    .onSubmit(addTask)
                Button("Add", action: addTask)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color(hex: "#34C759").opacity(0.75)))
                    .buttonStyle(.plain)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 9).fill(NotchTheme.cardBackground))
            .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(NotchTheme.border, lineWidth: 1))

            ScrollView {
                LazyVStack(spacing: 5) {
                    ForEach(filtered) { task in
                        HStack(spacing: 8) {
                            Button {
                                appState.tasks.toggle(task.id)
                            } label: {
                                Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(task.isDone ? Color(hex: "#34C759") : NotchTheme.secondaryText)
                            }
                            .buttonStyle(.plain)

                            Text(task.title)
                                .font(.system(size: 12))
                                .foregroundStyle(task.isDone ? NotchTheme.tertiaryText : .white)
                                .strikethrough(task.isDone)
                                .lineLimit(2)

                            Spacer()

                            Button {
                                appState.timers.startTimer(label: task.title, seconds: (task.estimatedMinutes ?? 25) * 60, linkedTaskId: task.id)
                                appState.showToast("Timer started")
                            } label: {
                                Image(systemName: "timer")
                                    .font(.system(size: 11))
                                    .foregroundStyle(Color(hex: "#FF9F0A"))
                            }
                            .buttonStyle(.plain)

                            Button {
                                appState.askAI(prompt: "Give me 3 concrete steps to finish: \(task.title)")
                            } label: {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 11))
                                    .foregroundStyle(Color(hex: "#D97757"))
                            }
                            .buttonStyle(.plain)

                            Button {
                                appState.tasks.delete(task.id)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 10.5))
                                    .foregroundStyle(NotchTheme.tertiaryText)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(RoundedRectangle(cornerRadius: 9).fill(NotchTheme.cardBackground))
                        .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(NotchTheme.border, lineWidth: 1))
                    }
                }
            }
        }
        .padding(.horizontal, 14)
    }

    private func addTask() {
        let value = draft
        draft = ""
        appState.tasks.add(title: value)
    }
}
