import SwiftUI
import StillpointCore

struct HomeworkTrackerView: View {
    @EnvironmentObject private var state: AppState
    @State private var statusFilter: String = "active"
    @State private var showingNewSheet = false

    private var filteredAssignments: [HomeworkAssignment] {
        switch statusFilter {
        case "active":
            return state.homeworkAssignments.filter { $0.status == .notStarted || $0.status == .inProgress }
        case "completed":
            return state.homeworkAssignments.filter { $0.status == .completed || $0.status == .skipped }
        default:
            return state.homeworkAssignments
        }
    }

    var body: some View {
        Group {
            if filteredAssignments.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "checkmark.seal")
                        .font(.system(size: 38, weight: .light))
                        .foregroundStyle(.tertiary)
                    Text(statusFilter == "active" ? "No active homework right now" : "No homework in this view")
                        .font(.headline)
                    Text("Completing any course module automatically assigns its companion between-session practice, or you can create a custom assignment.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 420)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(filteredAssignments) { hw in
                            HomeworkCardRow(assignment: hw)
                        }
                    }
                    .frame(maxWidth: 960)
                    .padding(24)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Therapeutic Homework")
                            .font(.headline)
                        Text("Between-session practices with due dates, completion tracking, and reflection feedback")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Picker("Filter", selection: $statusFilter) {
                        Text("Active").tag("active")
                        Text("Completed").tag("completed")
                        Text("All").tag("all")
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 240)

                    Button {
                        showingNewSheet = true
                    } label: {
                        Label("Custom Practice", systemImage: "plus")
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                Divider()
            }
            .background(.bar)
        }
        .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: .windowBackgroundColor))
        .sheet(isPresented: $showingNewSheet) {
            NewHomeworkSheet()
                .environmentObject(state)
        }
    }
}

private struct HomeworkCardRow: View {
    @EnvironmentObject private var state: AppState
    @State var assignment: HomeworkAssignment
    @State private var showingFeedback = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        FrameworkBadge(framework: assignment.framework)
                        Text(assignment.frequency.label)
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Color.secondary.opacity(0.1), in: Capsule())
                        Label(
                            "Due \(assignment.dueDate.formatted(date: .abbreviated, time: .omitted))",
                            systemImage: "calendar"
                        )
                        .font(.caption)
                        .foregroundStyle(assignment.isOverdue() ? Color.red : .secondary)
                    }
                    Text(assignment.title)
                        .font(.headline)
                    Text(assignment.instructions)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 6) {
                    Text("\(assignment.completionCount) / \(assignment.targetCount)")
                        .font(.subheadline.monospacedDigit().weight(.bold))
                    ProgressView(value: Double(assignment.completionCount), total: Double(max(1, assignment.targetCount)))
                        .frame(width: 110)
                        .tint(assignment.status == .completed ? .green : .accentColor)
                }
            }

            HStack(spacing: 8) {
                if assignment.status != .completed {
                    Button {
                        state.logHomeworkRep(assignment.id)
                    } label: {
                        Label("Log Practice (+1)", systemImage: "plus.circle.fill")
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)

                    Button {
                        var copy = assignment
                        copy.status = .completed
                        copy.completionCount = copy.targetCount
                        copy.completedAt = Date()
                        state.upsertHomework(copy)
                    } label: {
                        Label("Mark Complete", systemImage: "checkmark")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }

                Button {
                    showingFeedback.toggle()
                } label: {
                    Label("Feedback & Rating", systemImage: "star.bubble")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Spacer()

                Button(role: .destructive) {
                    state.deleteHomework(assignment.id)
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(.borderless)
            }

            if showingFeedback || !(assignment.feedback ?? "").isEmpty {
                Divider()
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 18) {
                        HStack(spacing: 4) {
                            Text("Helpfulness:")
                                .font(.caption.weight(.semibold))
                            ForEach(1...5, id: \.self) { star in
                                Button {
                                    assignment.helpfulness = star
                                    state.upsertHomework(assignment)
                                } label: {
                                    Image(systemName: (assignment.helpfulness ?? 0) >= star ? "star.fill" : "star")
                                        .foregroundStyle(.yellow)
                                        .font(.caption)
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        HStack(spacing: 4) {
                            Text("Difficulty:")
                                .font(.caption.weight(.semibold))
                            ForEach(1...5, id: \.self) { lvl in
                                Button {
                                    assignment.difficulty = lvl
                                    state.upsertHomework(assignment)
                                } label: {
                                    Text("\(lvl)")
                                        .font(.caption2.monospacedDigit().weight(.bold))
                                        .frame(width: 20, height: 20)
                                        .background(Circle().fill((assignment.difficulty ?? 0) == lvl ? Color.accentColor.opacity(0.25) : Color.secondary.opacity(0.1)))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    HStack {
                        TextField("What did you notice while doing this practice?", text: Binding(
                            get: { assignment.feedback ?? "" },
                            set: { assignment.feedback = $0 }
                        ))
                        .textFieldStyle(.roundedBorder)
                        .font(.callout)
                        Button("Save Note") {
                            state.upsertHomework(assignment)
                            showingFeedback = false
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
            }
        }
        .padding(16)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.quaternary))
    }
}

private struct NewHomeworkSheet: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var instructions = ""
    @State private var framework: TherapeuticFramework = .somatic
    @State private var frequency: HomeworkAssignment.Frequency = .daily
    @State private var targetCount: Int = 5
    @State private var dueInDays: Int = 7

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Create Custom Practice Assignment")
                .font(.title2.weight(.bold))

            TextField("Practice title (e.g., 5-minute coherent breathing before bed)", text: $title)
                .textFieldStyle(.roundedBorder)

            TextField("Instructions & notes…", text: $instructions, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .lineLimit(3...5)

            Picker("Therapeutic Framework", selection: $framework) {
                ForEach(TherapeuticFramework.allCases) { f in
                    Text(f.title).tag(f)
                }
            }

            HStack {
                Picker("Frequency", selection: $frequency) {
                    ForEach(HomeworkAssignment.Frequency.allCases, id: \.self) { freq in
                        Text(freq.label).tag(freq)
                    }
                }
                Stepper("Target reps: \(targetCount)", value: $targetCount, in: 1...30)
                Stepper("Due in \(dueInDays)d", value: $dueInDays, in: 1...30)
            }

            HStack {
                Button("Cancel") { dismiss() }
                Spacer()
                Button("Create Assignment") {
                    let due = Calendar.current.date(byAdding: .day, value: dueInDays, to: Date()) ?? Date()
                    let hw = HomeworkAssignment(
                        title: title.isEmpty ? "Personal practice" : title,
                        instructions: instructions,
                        framework: framework,
                        dueDate: due,
                        frequency: frequency,
                        targetCount: targetCount
                    )
                    state.upsertHomework(hw)
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(24)
        .frame(width: 520)
    }
}
