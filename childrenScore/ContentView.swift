//
//  ContentView.swift
//  childrenScore
//
//  Created by 白马 on 2026/04/14.
//

import SwiftUI

struct ContentView: View {
    private let familyName = "白马一家"
    private let userName = "白马"
    @State private var selectedTab: BottomTab = .home
    @State private var selectedPeriod: TimePeriod = .today
    @State private var visiblePeriod: TimePeriod = .today
    @State private var taskCardRotation: Double = 0
    @State private var isFlippingTaskCard = false
    @State private var showAddTaskSheet = false
    @State private var showEditHistoryDaySheet = false
    @State private var historyViewMode: HistoryViewMode = .byDate
    @State private var editingTaskID: UUID?
    @State private var editingWholeHistoryDayID: UUID?
    @State private var openedSwipeTaskID: String?
    @State private var showFamilyMembersSheet = false
    @State private var newMemberName = ""
    @State private var fireworkTaskIDs: Set<UUID> = []
    @State private var historyDays: [HistoryDay] = [
        .init(date: "2026-04-13", chores: ["小明：浇花 +5", "小红：洗碗 +12", "小刚：收拾书桌 +9"]),
        .init(date: "2026-04-12", chores: ["小美：整理玩具 +10", "小明：擦餐桌 +6"]),
        .init(date: "2026-04-11", chores: ["小红：倒垃圾 +8", "小美：叠衣服 +7", "小明：扫地 +10"]),
        .init(date: "2026-04-06", chores: ["小刚：整理鞋柜 +11", "小红：擦窗台 +6"]),
        .init(date: "2026-04-01", chores: ["小美：整理书架 +9", "小明：拖地 +10"]),
        .init(date: "2026-03-27", chores: ["小红：清理冰箱 +12", "小刚：倒垃圾 +8"]),
        .init(date: "2026-03-20", chores: ["小明：擦餐桌 +6", "小美：叠衣服 +7"]),
        .init(date: "2026-03-12", chores: ["小刚：收拾阳台 +13", "小红：洗碗 +10"]),
        .init(date: "2026-02-25", chores: ["小美：整理玩具 +10", "小明：浇花 +5"]),
        .init(date: "2026-02-10", chores: ["小红：扫地 +10", "小刚：整理书桌 +9"]),
        .init(date: "2026-01-18", chores: ["小明：清理鱼缸 +14", "小美：擦门把手 +5"]),
        .init(date: "2025-12-22", chores: ["小刚：整理衣柜 +12", "小红：拖地 +10"]),
        .init(date: "2025-11-15", chores: ["小美：整理文具 +8", "小明：洗碗 +12"]),
        .init(date: "2025-09-03", chores: ["小红：整理厨房台面 +11", "小刚：擦黑板 +6"]),
        .init(date: "2025-07-19", chores: ["小明：收拾客厅 +10", "小美：倒垃圾 +8"]),
        .init(date: "2024-12-30", chores: ["小红：年末大扫除 +20", "小刚：整理储物间 +15"]),
        .init(date: "2024-08-14", chores: ["小美：整理衣物 +9", "小明：擦地板 +11"]),
        .init(date: "2024-03-09", chores: ["小刚：修剪花枝 +10", "小红：清洁洗手台 +7"]),
        .init(date: "2023-12-05", chores: ["小明：清理书房 +13", "小美：擦餐椅 +6"])
    ]
    @State private var todayTasks: [TaskItem] = [
        .init(title: "整理玩具", points: 10, status: "待完成", assignee: "小明"),
        .init(title: "倒垃圾", points: 8, status: "待完成", assignee: "小红"),
        .init(title: "擦餐桌", points: 6, status: "已完成", assignee: "小明")
    ]
    @State private var members: [MemberScore] = [
        .init(name: "小明", score: 0),
        .init(name: "小红", score: 0),
        .init(name: "小刚", score: 0),
        .init(name: "小美", score: 0)
    ]
    
    private var memberCount: Int { members.count }
    
    private var memberNames: [String] {
        members.map(\.name)
    }

    private var scoreByMemberFromHistory: [String: Int] {
        var result: [String: Int] = [:]
        for day in historyDays {
            for line in day.chores {
                let parsed = parseHistoryChoreLine(line)
                let normalized = normalizeAssignee(parsed.assignee)
                guard normalized != "未分配" else { continue }
                result[normalized, default: 0] += parsed.points
            }
        }
        return result
    }

    private var rankedMembers: [MemberScore] {
        memberNames
            .map { name in
                MemberScore(name: name, score: scoreByMemberFromHistory[name, default: 0])
            }
            .sorted { $0.score > $1.score }
    }
    
    private var todayTaskGroups: [TodayTaskGroup] {
        var buckets: [String: [TodayTaskRef]] = [:]
        for (index, task) in todayTasks.enumerated() {
            buckets[task.assignee, default: []].append(.init(index: index, task: task))
        }
        
        let known = memberNames.compactMap { name -> TodayTaskGroup? in
            guard let refs = buckets[name], !refs.isEmpty else { return nil }
            return TodayTaskGroup(memberName: name, refs: refs)
        }
        
        let others = buckets
            .filter { !memberNames.contains($0.key) && !$0.value.isEmpty }
            .map { TodayTaskGroup(memberName: $0.key, refs: $0.value) }
            .sorted { $0.memberName < $1.memberName }
        
        return known + others
    }

    private var historyByMemberGroups: [HistoryMemberGroup] {
        let sortedDates = historyDays.sorted {
            historyDayTimestamp(from: $0.date) > historyDayTimestamp(from: $1.date)
        }

        return memberNames.map { memberName in
            var entries: [HistoryMemberEntry] = []
            for day in sortedDates {
                for line in day.chores {
                    let parsed = parseHistoryChoreLine(line)
                    if normalizeAssignee(parsed.assignee) == memberName {
                        entries.append(
                            HistoryMemberEntry(
                                dayID: day.id,
                                sourceLine: line,
                                date: day.date,
                                choreText: "\(parsed.name) +\(parsed.points)"
                            )
                        )
                    }
                }
            }
            return HistoryMemberGroup(memberName: memberName, entries: entries)
        }
        .filter { !$0.entries.isEmpty }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            if selectedTab == .home {
                homePage
            } else if selectedTab == .points {
                pointsPage
            } else {
                settingsPage
            }
            bottomBar
        }
        .overlay {
            ZStack {
                if showFamilyMembersSheet {
                    familyMembersOverlay
                        .transition(
                            .move(edge: .top).combined(with: .opacity)
                        )
                }
                if showAddTaskSheet {
                    addTaskOverlay
                        .transition(
                            .move(edge: .bottom).combined(with: .opacity)
                        )
                }
                if showEditHistoryDaySheet {
                    editHistoryDayOverlay
                        .transition(
                            .move(edge: .bottom).combined(with: .opacity)
                        )
                }
            }
            .zIndex(10)
        }
        .background(Color.black.ignoresSafeArea())
    }
    
    private var homePage: some View {
        VStack(spacing: 0) {
            homeTitleUnit
            familyInfoUnit
            periodSwitchUnit
            taskListUnit
        }
        .onChange(of: selectedPeriod) { newValue in
            animateTaskCardFlip(to: newValue)
        }
    }
    
    private var homeTitleUnit: some View {
        HStack {
            Text("家庭房间")
                .font(.title2.bold())
                .foregroundStyle(.white)
            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                    showFamilyMembersSheet.toggle()
                }
            } label: {
                Image(systemName: "person.3.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .background(Color.white.opacity(0.18))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("显示家庭成员")
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 6)
    }
    
    private var familyMembersOverlay: some View {
        ZStack(alignment: .top) {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        showFamilyMembersSheet = false
                    }
                }
            
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("家庭成员")
                        .font(.headline)
                        .foregroundStyle(.white)
                    Spacer()
                    Text("已添加 \(memberCount) 人")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.75))
                }
                
                Divider().overlay(Color.white.opacity(0.2))
                
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(memberNames.sorted(), id: \.self) { name in
                            HStack {
                                Text(name)
                                    .font(.body.weight(.medium))
                                    .foregroundStyle(.white)
                            }
                            .padding(.vertical, 6)
                        }
                    }
                }
                .frame(maxHeight: 220)
                
                Divider().overlay(Color.white.opacity(0.2))
                
                HStack(spacing: 10) {
                    TextField("新成员姓名", text: $newMemberName)
                        .textFieldStyle(.plain)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(Color.white.opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .submitLabel(.done)
                        .onSubmit { addFamilyMemberIfPossible() }
                    
                    Button {
                        addFamilyMemberIfPossible()
                    } label: {
                        Text("添加")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Color.accentColor.opacity(0.85))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
            )
            .padding(.horizontal, 20)
            .padding(.top, 90)
        }
    }
    
    private func addFamilyMemberIfPossible() {
        let name = newMemberName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        guard !members.contains(where: { $0.name == name }) else { return }
        members.append(MemberScore(name: name, score: 0))
        newMemberName = ""
        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
            showFamilyMembersSheet = false
        }
    }
    
    private var familyInfoUnit: some View {
        HStack {
            Text("\(familyName) · 已添加 \(memberCount) 人")
                .foregroundStyle(.gray)
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
    }
    
    private var periodSwitchUnit: some View {
        GeometryReader { geo in
            let fullWidth = geo.size.width
            let itemWidth = fullWidth / 2
            
            ZStack {
                Capsule()
                    .fill(Color.gray.opacity(0.35))
                
                Capsule()
                    .fill(Color.white.opacity(0.2))
                    .frame(width: itemWidth - 8, height: 40)
                    .offset(x: periodBubbleOffset(itemWidth: itemWidth))
                
                HStack(spacing: 0) {
                    periodButton(.today, title: "今天")
                    periodButton(.history, title: "以往")
                }
            }
        }
        .frame(height: 43)
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .animation(.spring(response: 0.28, dampingFraction: 0.8), value: selectedPeriod)
    }

    private var historyModeSwitchUnit: some View {
        HStack(spacing: 10) {
            historyModeButton(.byDate, title: "时间")
            historyModeButton(.byMember, title: "人名")
            Spacer()
        }
    }
    
    private var taskListUnit: some View {
        ZStack(alignment: .bottomTrailing) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(visiblePeriod == .today ? "任务清单" : "历史家务记录")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .padding(.top, 16)
                    
                    if visiblePeriod == .today {
                        ForEach(todayTaskGroups) { group in
                            Text(group.memberName)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.9))
                                .padding(.top, 6)
                                .padding(.bottom, 2)
                            
                            ForEach(group.refs) { ref in
                                SwipeRevealRow(
                                    rowID: ref.task.id.uuidString,
                                    openedRowID: $openedSwipeTaskID,
                                    showsEditAction: true,
                                    onEdit: { startEditingTask(ref.task.id) },
                                    onDelete: { deleteTask(ref.task.id) }
                                ) {
                                    taskRow(ref.task) {
                                        completeTodayTask(at: ref.index)
                                    }
                                }
                            }
                        }
                    } else {
                        historyModeSwitchUnit
                            .padding(.top, 2)
                            .padding(.bottom, 4)

                        if historyViewMode == .byDate {
                            HistoryByDateSectionView(
                                historyDays: historyDays,
                                openedRowID: $openedSwipeTaskID,
                                parseHistoryChoreLine: parseHistoryChoreLine,
                                normalizeAssignee: normalizeAssignee,
                                onDeleteDay: deleteHistoryDay
                            )
                        } else {
                            HistoryByMemberSectionView(
                                groups: historyByMemberGroups,
                                openedRowID: $openedSwipeTaskID,
                                onEditGroup: editHistoryMemberGroup,
                                onDeleteGroup: deleteHistoryMemberGroup
                            )
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 90)
            }
            .refreshable {
                guard visiblePeriod == .history, historyViewMode == .byDate else { return }
                openedSwipeTaskID = nil
                sortHistoryDaysNewestFirst()
            }
            
            Button {
                if visiblePeriod == .today {
                    withAnimation {
                        editingTaskID = nil
                        showAddTaskSheet = true
                    }
                } else {
                    withAnimation {
                        editingWholeHistoryDayID = nil
                        showEditHistoryDaySheet = true
                    }
                }
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(width: 58, height: 58)
                    .background(Color.white.opacity(0.8))
                    .clipShape(Circle())
                    .shadow(color: .black.opacity(0.25), radius: 8, x: 0, y: 4)
            }
            .buttonStyle(.plain)
            .padding(.trailing, 24)
            .padding(.bottom, 24)
        }
        .background(Color.black)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white.opacity(0.55), lineWidth: 1.6)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal, 10)
        .padding(.top, 10)
        .rotation3DEffect(
            .degrees(taskCardRotation),
            axis: (x: 0, y: 1, z: 0),
            perspective: 0.8
        )
        .onAppear {
            sortHistoryDaysNewestFirst()
        }
        .onChange(of: visiblePeriod) { newValue in
            if newValue == .history {
                sortHistoryDaysNewestFirst()
            }
        }
    }
    
    private var addTaskOverlay: some View {
        let editingTask = todayTasks.first(where: { $0.id == editingTaskID })
        let isNewTask = editingTaskID == nil
        let assigneeChoices: [String] = {
            let names = memberNames
            if let task = editingTask, !names.contains(task.assignee) {
                return [task.assignee] + names
            }
            return names
        }()
        return AddTaskSheetView(
            sheetTitle: isNewTask ? "新增任务" : "编辑任务",
            actionTitle: isNewTask ? "保存" : "更新",
            assigneeChoices: assigneeChoices,
            initialAssignee: editingTask?.assignee ?? memberNames.first ?? "",
            initialTaskName: editingTask?.title ?? "",
            initialPoints: editingTask?.points ?? 10,
            onClose: {
                withAnimation {
                    showAddTaskSheet = false
                }
                editingTaskID = nil
            },
            onSave: { title, points, assignee in
                if let editingTaskID,
                   let index = todayTasks.firstIndex(where: { $0.id == editingTaskID }) {
                    todayTasks[index].title = title
                    todayTasks[index].points = points
                    todayTasks[index].assignee = assignee
                } else {
                    todayTasks.insert(
                        .init(
                            title: title,
                            points: points,
                            status: "待完成",
                            assignee: assignee
                        ),
                        at: 0
                    )
                    selectedPeriod = .today
                    visiblePeriod = .today
                }

                editingTaskID = nil

                withAnimation {
                    showAddTaskSheet = false
                }
            }
        )
        .frame(maxWidth: 520, maxHeight: 520)
        .padding(.horizontal, 20)
        .padding(.bottom, 108)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
    }
    
    @ViewBuilder
    private var editHistoryDayOverlay: some View {
        if let dayID = editingWholeHistoryDayID,
           let dayIndex = historyDays.firstIndex(where: { $0.id == dayID }) {
            let existingDateSet = Set(
                historyDays
                    .enumerated()
                    .filter { $0.offset != dayIndex }
                    .map { $0.element.date }
            )
            EditHistoryDaySheetView(
                date: historyDays[dayIndex].date,
                chores: historyDays[dayIndex].chores,
                memberNames: memberNames,
                existingDateSet: existingDateSet,
                onClose: {
                    withAnimation {
                        showEditHistoryDaySheet = false
                    }
                    editingWholeHistoryDayID = nil
                },
                onSave: { newDate, newChores in
                    historyDays[dayIndex].date = newDate
                    historyDays[dayIndex].chores = newChores
                    sortHistoryDaysNewestFirst()
                    editingWholeHistoryDayID = nil
                    withAnimation {
                        showEditHistoryDaySheet = false
                    }
                }
            )
            .frame(maxWidth: 520, maxHeight: 520)
            .padding(.horizontal, 20)
            .padding(.bottom, 108)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        } else {
            let existingDateSet = Set(historyDays.map(\.date))
            EditHistoryDaySheetView(
                date: Self.defaultHistoryDateString(),
                chores: [],
                memberNames: memberNames,
                existingDateSet: existingDateSet,
                onClose: {
                    withAnimation {
                        showEditHistoryDaySheet = false
                    }
                    editingWholeHistoryDayID = nil
                },
                onSave: { newDate, newChores in
                    historyDays.append(.init(date: newDate, chores: newChores))
                    sortHistoryDaysNewestFirst()
                    editingWholeHistoryDayID = nil
                    withAnimation {
                        showEditHistoryDaySheet = false
                    }
                }
            )
            .frame(maxWidth: 520, maxHeight: 520)
            .padding(.horizontal, 20)
            .padding(.bottom, 108)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        }
    }
    
    private var pointsPage: some View {
        PointsView(members: rankedMembers, historyDays: historyDays)
    }
    
    private var settingsPage: some View {
        SettingsView(
            userName: userName,
            onPersonalSettingsTap: {
                // 预留：跳转个人设置页
            },
            onAddMemberTap: {
                // 预留：打开添加成员弹窗
            }
        )
    }
    
    private func completeTodayTask(at index: Int) {
        guard todayTasks.indices.contains(index) else { return }
        let taskID = todayTasks[index].id
        withAnimation(.easeInOut(duration: 0.28)) {
            todayTasks[index].status = todayTasks[index].status == "已完成" ? "待完成" : "已完成"
        }
        
        if todayTasks[index].status == "已完成" {
            fireworkTaskIDs.insert(taskID)
        }
    }
    
    private func deleteTask(_ id: UUID) {
        withAnimation(.easeInOut(duration: 0.2)) {
            todayTasks.removeAll { $0.id == id }
        }
    }
    
    private func startEditingTask(_ id: UUID) {
        guard todayTasks.contains(where: { $0.id == id }) else { return }
        editingTaskID = id
        withAnimation {
            showAddTaskSheet = true
        }
    }
    
    private func startEditingHistoryDay(dayID: UUID) {
        editingWholeHistoryDayID = dayID
        withAnimation {
            showEditHistoryDaySheet = true
        }
    }
    
    private func deleteHistoryDay(_ dayID: UUID) {
        withAnimation(.easeInOut(duration: 0.2)) {
            historyDays.removeAll { $0.id == dayID }
        }
    }

    private func editHistoryMemberGroup(_ group: HistoryMemberGroup) {
        guard let first = group.entries.first else { return }
        startEditingHistoryDay(dayID: first.dayID)
    }

    private func deleteHistoryMemberGroup(_ group: HistoryMemberGroup) {
        let targets = Set(group.entries.map { "\($0.dayID.uuidString)|\($0.sourceLine)" })
        withAnimation(.easeInOut(duration: 0.2)) {
            historyDays = historyDays.compactMap { day in
                var updated = day
                updated.chores.removeAll { line in
                    targets.contains("\(day.id.uuidString)|\(line)")
                }
                return updated.chores.isEmpty ? nil : updated
            }
        }
    }
    
    /// 按日期从新到旧排列（列表越靠上越新）；无法解析的日期排在最后。
    private func sortHistoryDaysNewestFirst() {
        historyDays.sort {
            historyDaySortTimestamp($0) > historyDaySortTimestamp($1)
        }
    }
    
    private static func defaultHistoryDateString() -> String {
        let df = DateFormatter()
        df.calendar = Calendar(identifier: .gregorian)
        df.locale = Locale(identifier: "en_US_POSIX")
        df.timeZone = TimeZone.current
        df.dateFormat = "yyyy-MM-dd"
        return df.string(from: Date())
    }
    
    private func historyDaySortTimestamp(_ day: HistoryDay) -> TimeInterval {
        historyDayTimestamp(from: day.date)
    }

    private func historyDayTimestamp(from dateString: String) -> TimeInterval {
        let trimmed = dateString.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return Date.distantPast.timeIntervalSince1970
        }
        let df = DateFormatter()
        df.calendar = Calendar(identifier: .gregorian)
        df.locale = Locale(identifier: "en_US_POSIX")
        df.timeZone = TimeZone.current
        
        let formats = [
            "yyyy-MM-dd",
            "yyyy/MM/dd",
            "yyyy-M-d",
            "yyyy/M/d",
            "yyyy年M月d日",
            "yyyy年MM月dd日"
        ]
        for format in formats {
            df.dateFormat = format
            if let d = df.date(from: trimmed) {
                return d.timeIntervalSince1970
            }
        }
        if trimmed.count >= 10 {
            let prefix = String(trimmed.prefix(10))
            df.dateFormat = "yyyy-MM-dd"
            if let d = df.date(from: prefix) {
                return d.timeIntervalSince1970
            }
        }
        return Date.distantPast.timeIntervalSince1970
    }

    private func parseHistoryChoreLine(_ line: String) -> (assignee: String, name: String, points: Int) {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        let parts = trimmed.split(separator: "：", maxSplits: 1, omittingEmptySubsequences: false)
        let assignee = parts.count > 1
            ? String(parts[0]).trimmingCharacters(in: .whitespacesAndNewlines)
            : "未分配"
        let chorePart = parts.count > 1 ? String(parts[1]) : trimmed
        let scoreParts = chorePart.split(separator: "+", maxSplits: 1, omittingEmptySubsequences: false)
        let nameRaw = scoreParts.first.map(String.init) ?? chorePart
        let choreName = nameRaw.trimmingCharacters(in: .whitespacesAndNewlines)
        let pointsRaw = scoreParts.count > 1 ? String(scoreParts[1]) : ""
        let points = Int(pointsRaw.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 10
        return (
            assignee.isEmpty ? "未分配" : assignee,
            choreName,
            min(100, max(1, points))
        )
    }

    private func normalizeAssignee(_ assignee: String) -> String {
        memberNames.contains(assignee) ? assignee : "未分配"
    }
    
    private func taskRow(_ task: TaskItem, onStatusTap: (() -> Void)? = nil) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(task.title)
                    .fontWeight(.semibold)
                    .foregroundStyle(.black)
                Text("+\(task.points) 积分")
                    .font(.caption)
                    .foregroundStyle(.black.opacity(0.75))
            }
            
            Spacer()
            
            if let onStatusTap {
                Button {
                    onStatusTap()
                } label: {
                    statusBadge(task)
                }
                .buttonStyle(.plain)
                .overlay {
                    if fireworkTaskIDs.contains(task.id) {
                        FireworkBurstView {
                            fireworkTaskIDs.remove(task.id)
                        }
                        .offset(y: -2)
                        .allowsHitTesting(false)
                    }
                }
            } else {
                statusBadge(task)
            }
        }
        .padding()
        .background(task.status == "已完成" ? Color.white.opacity(0.35) : Color.white.opacity(0.7))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .animation(.easeInOut(duration: 0.28), value: task.status)
    }
    
    private func statusBadge(_ task: TaskItem) -> some View {
        Text(task.status)
            .font(.caption)
            .foregroundStyle(task.status == "已完成" ? .white : .black)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(task.status == "已完成" ? Color.blue : Color.white.opacity(0.7))
            .clipShape(Capsule())
    }
    
    private struct TaskItem: Identifiable {
        let id: UUID
        var title: String
        var points: Int
        var status: String
        var assignee: String
        
        init(id: UUID = UUID(), title: String, points: Int, status: String, assignee: String = "未分配") {
            self.id = id
            self.title = title
            self.points = points
            self.status = status
            self.assignee = assignee
        }
    }
    
    private struct TodayTaskRef: Identifiable {
        let id: UUID
        let index: Int
        let task: TaskItem
        
        init(index: Int, task: TaskItem) {
            self.id = task.id
            self.index = index
            self.task = task
        }
    }
    
    private struct TodayTaskGroup: Identifiable {
        let id = UUID()
        let memberName: String
        let refs: [TodayTaskRef]
    }

    private struct SwipeRevealRow<Content: View>: View {
        let rowID: String
        @Binding var openedRowID: String?
        let showsEditAction: Bool
        let onEdit: () -> Void
        let onDelete: () -> Void
        @ViewBuilder let content: () -> Content
        
        @State private var settledOffset: CGFloat = 0
        @GestureState private var dragOffset: CGFloat = 0
        
        private let actionWidth: CGFloat = 56
        private var maxReveal: CGFloat { actionWidth * (showsEditAction ? 2 : 1) + 24 }
        
        var body: some View {
            ZStack(alignment: .trailing) {
                HStack(spacing: 8) {
                    if showsEditAction {
                        Button(action: {
                            closeRow()
                            onEdit()
                        }) {
                            Image(systemName: "pencil")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: actionWidth, height: 44)
                                .background(Color.blue)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                    }
                    
                    Button(action: {
                        closeRow()
                        onDelete()
                    }) {
                        Image(systemName: "trash")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: actionWidth, height: 44)
                            .background(Color.red)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
                .padding(.trailing, 12)
                .opacity(currentOffset < -8 ? 1 : 0)
                
                content()
                    .contentShape(Rectangle())
                    .offset(x: currentOffset)
                    .simultaneousGesture(
                        DragGesture(minimumDistance: 12)
                            .updating($dragOffset) { value, state, _ in
                                let isHorizontal = abs(value.translation.width) > abs(value.translation.height)
                                state = isHorizontal ? value.translation.width : 0
                            }
                            .onEnded { value in
                                let isHorizontal = abs(value.translation.width) > abs(value.translation.height)
                                guard isHorizontal else { return }
                                let target = settledOffset + value.translation.width
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.9)) {
                                    if target < -(maxReveal * 0.45) {
                                        settledOffset = -maxReveal
                                        openedRowID = rowID
                                    } else {
                                        settledOffset = 0
                                        if openedRowID == rowID {
                                            openedRowID = nil
                                        }
                                    }
                                }
                            }
                    )
                    .onTapGesture {
                        if settledOffset != 0 {
                            closeRow()
                        }
                    }
                    .onChange(of: openedRowID) { newValue in
                        if newValue != rowID, settledOffset != 0 {
                            closeRow()
                        }
                    }
            }
        }
        
        private var currentOffset: CGFloat {
            min(0, max(-maxReveal, settledOffset + dragOffset))
        }
        
        private func closeRow() {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.9)) {
                settledOffset = 0
            }
            if openedRowID == rowID {
                openedRowID = nil
            }
        }
    }
    
    struct HistoryDay: Identifiable {
        let id: UUID
        var date: String
        var chores: [String]

        init(id: UUID = UUID(), date: String, chores: [String]) {
            self.id = id
            self.date = date
            self.chores = chores
        }
    }
    
    private struct HistoryChoreDraft: Identifiable {
        let id: UUID
        var assignee: String
        var name: String
        var points: Int
        
        init(id: UUID = UUID(), assignee: String = "", name: String, points: Int) {
            self.id = id
            self.assignee = assignee
            self.name = name
            self.points = points
        }
    }
    
    private struct EditHistoryDaySheetView: View {
        let onClose: () -> Void
        let onSave: (String, [String]) -> Void
        let memberNames: [String]
        let existingDateSet: Set<String>
        @State private var selectedDate: Date
        @State private var showDateCalendarSheet = false
        @State private var showDuplicateDateAlert = false
        @State private var choreDrafts: [HistoryChoreDraft]
        @State private var pendingScrollToID: UUID?
        @State private var openedChoreRowID: UUID?
        
        init(
            date: String,
            chores: [String],
            memberNames: [String],
            existingDateSet: Set<String>,
            onClose: @escaping () -> Void,
            onSave: @escaping (String, [String]) -> Void
        ) {
            self.onClose = onClose
            self.onSave = onSave
            self.memberNames = memberNames
            self.existingDateSet = existingDateSet
            _selectedDate = State(initialValue: Self.parseDate(from: date))
            let drafts: [HistoryChoreDraft] = chores.isEmpty
                ? [HistoryChoreDraft(assignee: memberNames.first ?? "未分配", name: "", points: 10)]
                : chores.map { line in
                    let parsed = Self.parseChoreLine(line)
                    return HistoryChoreDraft(
                        assignee: parsed.assignee,
                        name: parsed.name,
                        points: parsed.points
                    )
                }
            _choreDrafts = State(initialValue: drafts)
        }
        
        private var dateDisplayText: String {
            let df = DateFormatter()
            df.locale = Locale(identifier: "zh_CN")
            df.dateStyle = .long
            df.timeStyle = .none
            df.calendar = Calendar(identifier: .gregorian)
            df.timeZone = TimeZone.current
            return df.string(from: selectedDate)
        }
        
        var body: some View {
            VStack(spacing: 0) {
                HStack {
                    Text("编辑历史记录")
                        .font(.headline)
                        .foregroundStyle(.white)
                    Spacer()
                    Button("关闭") {
                        onClose()
                    }
                    .foregroundStyle(.white.opacity(0.85))
                }
                .padding(.horizontal, 16)
                .padding(.top, 14)
                
                VStack(alignment: .leading, spacing: 12) {
                    Text("日期")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.9))
                    Button {
                        showDateCalendarSheet = true
                    } label: {
                        HStack {
                            Text(dateDisplayText)
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.leading)
                            Spacer()
                            Image(systemName: "calendar")
                                .foregroundStyle(.white.opacity(0.85))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(Color.white.opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                    .sheet(isPresented: $showDateCalendarSheet) {
                        NavigationStack {
                            DatePicker(
                                "选择日期",
                                selection: $selectedDate,
                                displayedComponents: .date
                            )
                            .datePickerStyle(.graphical)
                            .padding()
                            .navigationTitle("选择日期")
                            .navigationBarTitleDisplayMode(.inline)
                            .toolbar {
                                ToolbarItem(placement: .confirmationAction) {
                                    Button("完成") {
                                        showDateCalendarSheet = false
                                    }
                                }
                            }
                        }
                        .presentationDetents([.large])
                    }
                    
                    HStack {
                        Text("家务列表")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.9))
                        Spacer()
                        Button {
                            let newDraft = HistoryChoreDraft(
                                assignee: memberNames.first ?? "未分配",
                                name: "",
                                points: 10
                            )
                            withAnimation(.easeInOut(duration: 0.2)) {
                                choreDrafts.append(newDraft)
                            }
                            pendingScrollToID = newDraft.id
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.black)
                                .frame(width: 28, height: 28)
                                .background(Color.white.opacity(0.85))
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 4)
                    
                    ScrollViewReader { proxy in
                        ScrollView {
                            VStack(alignment: .leading, spacing: 2) {
                                ForEach(choreDrafts) { draft in
                                    ChoreSwipeDeleteRow(
                                        rowID: draft.id,
                                        openedRowID: $openedChoreRowID,
                                        onDelete: { deleteDraft(draft.id) }
                                    ) {
                                        HStack(alignment: .center, spacing: 10) {
                                            Menu {
                                                ForEach(memberNames, id: \.self) { name in
                                                    Button(name) {
                                                        assigneeBinding(for: draft.id).wrappedValue = name
                                                    }
                                                }
                                            } label: {
                                                HStack(spacing: 6) {
                                                    Text(assigneeBinding(for: draft.id).wrappedValue)
                                                        .foregroundStyle(.white)
                                                    Image(systemName: "chevron.up.chevron.down")
                                                        .font(.caption2.weight(.semibold))
                                                        .foregroundStyle(.white.opacity(0.65))
                                                }
                                                .frame(width: 94)
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 10)
                                                .background(Color.white.opacity(0.14))
                                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                            }
                                            .buttonStyle(.plain)

                                            TextField("家务名称", text: nameBinding(for: draft.id))
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 10)
                                                .background(Color.white.opacity(0.14))
                                                .foregroundStyle(.white)
                                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                                .frame(maxWidth: .infinity, alignment: .leading)
                                            
                                            Picker("积分", selection: pointsBinding(for: draft.id)) {
                                                ForEach(1...100, id: \.self) { point in
                                                    Text("\(point)")
                                                        .foregroundStyle(.white)
                                                }
                                            }
                                            .pickerStyle(.wheel)
                                            .frame(width: 92, height: 100)
                                            .clipped()
                                        }
                                        .id(draft.id)
                                        .padding(.vertical, 1)
                                    }
                                }
                            }
                        }
                        .scrollIndicators(.visible)
                        .frame(maxHeight: 260)
                        .onChange(of: pendingScrollToID) { targetID in
                            guard let targetID else { return }
                            withAnimation(.easeInOut(duration: 0.2)) {
                                proxy.scrollTo(targetID, anchor: .bottom)
                            }
                            pendingScrollToID = nil
                        }
                    }
                }
                .padding(16)
                
                HStack(spacing: 12) {
                    Button("取消") {
                        onClose()
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.gray.opacity(0.35))
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    
                    Button("更新") {
                        let dateString = Self.formatDateForStorage(selectedDate)
                        if existingDateSet.contains(dateString) {
                            showDuplicateDateAlert = true
                            return
                        }
                        let lines = choreDrafts
                            .map { draft in
                                (
                                    draft.assignee.trimmingCharacters(in: .whitespacesAndNewlines),
                                    draft.name.trimmingCharacters(in: .whitespacesAndNewlines),
                                    draft.points
                                )
                            }
                            .filter { !$0.1.isEmpty }
                            .map { assignee, name, points in
                                let normalizedAssignee = memberNames.contains(assignee) ? assignee : "未分配"
                                return "\(normalizedAssignee.isEmpty ? "未分配" : normalizedAssignee)：\(name) +\(points)"
                            }
                        onSave(dateString, lines)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.blue.opacity(0.9))
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .padding(16)
            }
            .background(Color.black.opacity(0.95))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .alert("日期重复", isPresented: $showDuplicateDateAlert) {
                Button("我知道了", role: .cancel) {}
            } message: {
                Text("该日期已经存在，请选择其他日期。")
            }
        }
        
        private func nameBinding(for id: UUID) -> Binding<String> {
            Binding(
                get: {
                    guard let index = choreDrafts.firstIndex(where: { $0.id == id }) else { return "" }
                    return choreDrafts[index].name
                },
                set: { newValue in
                    guard let index = choreDrafts.firstIndex(where: { $0.id == id }) else { return }
                    choreDrafts[index].name = newValue
                }
            )
        }

        private func assigneeBinding(for id: UUID) -> Binding<String> {
            Binding(
                get: {
                    guard let index = choreDrafts.firstIndex(where: { $0.id == id }) else { return "未分配" }
                    return choreDrafts[index].assignee.isEmpty ? "未分配" : choreDrafts[index].assignee
                },
                set: { newValue in
                    guard let index = choreDrafts.firstIndex(where: { $0.id == id }) else { return }
                    choreDrafts[index].assignee = newValue
                }
            )
        }
        
        private func pointsBinding(for id: UUID) -> Binding<Int> {
            Binding(
                get: {
                    guard let index = choreDrafts.firstIndex(where: { $0.id == id }) else { return 10 }
                    return choreDrafts[index].points
                },
                set: { newValue in
                    guard let index = choreDrafts.firstIndex(where: { $0.id == id }) else { return }
                    choreDrafts[index].points = newValue
                }
            )
        }
        
        private func deleteDraft(_ id: UUID) {
            withAnimation(.easeInOut(duration: 0.2)) {
                choreDrafts.removeAll { $0.id == id }
                if choreDrafts.isEmpty {
                    choreDrafts.append(HistoryChoreDraft(assignee: memberNames.first ?? "未分配", name: "", points: 10))
                }
            }
        }

        private static func parseChoreLine(_ line: String) -> (assignee: String, name: String, points: Int) {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            let parts = trimmed.split(separator: "：", maxSplits: 1, omittingEmptySubsequences: false)
            let assignee = parts.count > 1
                ? String(parts[0]).trimmingCharacters(in: .whitespacesAndNewlines)
                : "未分配"
            let chorePart = parts.count > 1 ? String(parts[1]) : trimmed
            let scoreParts = chorePart.split(separator: "+", maxSplits: 1, omittingEmptySubsequences: false)
            let nameRaw = scoreParts.first.map(String.init) ?? chorePart
            let name = nameRaw.trimmingCharacters(in: .whitespacesAndNewlines)
            let pointsRaw = scoreParts.count > 1 ? String(scoreParts[1]) : ""
            let points = Int(pointsRaw.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 10
            return (
                assignee.isEmpty ? "未分配" : assignee,
                name,
                min(100, max(1, points))
            )
        }
        
        private struct ChoreSwipeDeleteRow<Content: View>: View {
            let rowID: UUID
            @Binding var openedRowID: UUID?
            let onDelete: () -> Void
            @ViewBuilder let content: () -> Content
            
            @State private var settledOffset: CGFloat = 0
            @GestureState private var dragOffset: CGFloat = 0
            private let actionWidth: CGFloat = 56
            private var maxReveal: CGFloat { actionWidth + 14 }
            
            var body: some View {
                ZStack(alignment: .trailing) {
                    Button(action: {
                        closeRow()
                        onDelete()
                    }) {
                        Image(systemName: "trash")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: actionWidth, height: 44)
                            .background(Color.red)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .padding(.trailing, 10)
                    .opacity(currentOffset < -8 ? 1 : 0)
                    
                    content()
                        .contentShape(Rectangle())
                        .offset(x: currentOffset)
                        .gesture(
                            DragGesture(minimumDistance: 10)
                                .updating($dragOffset) { value, state, _ in
                                    let isHorizontal = abs(value.translation.width) > abs(value.translation.height)
                                    state = isHorizontal ? value.translation.width : 0
                                }
                                .onEnded { value in
                                    let isHorizontal = abs(value.translation.width) > abs(value.translation.height)
                                    guard isHorizontal else { return }

                                    let target = settledOffset + value.translation.width
                                    withAnimation(.spring(response: 0.25, dampingFraction: 0.9)) {
                                        if target < -(maxReveal * 0.45) {
                                            settledOffset = -maxReveal
                                            openedRowID = rowID
                                        } else {
                                            settledOffset = 0
                                            if openedRowID == rowID {
                                                openedRowID = nil
                                            }
                                        }
                                    }
                                }
                        )
                        .onTapGesture {
                            if settledOffset != 0 {
                                closeRow()
                            }
                        }
                        .onChange(of: openedRowID) { newValue in
                            if newValue != rowID, settledOffset != 0 {
                                closeRow()
                            }
                        }
                }
            }
            
            private var currentOffset: CGFloat {
                min(0, max(-maxReveal, settledOffset + dragOffset))
            }
            
            private func closeRow() {
                withAnimation(.spring(response: 0.25, dampingFraction: 0.9)) {
                    settledOffset = 0
                }
                if openedRowID == rowID {
                    openedRowID = nil
                }
            }
        }
        
        private static func formatDateForStorage(_ date: Date) -> String {
            let df = DateFormatter()
            df.calendar = Calendar(identifier: .gregorian)
            df.locale = Locale(identifier: "en_US_POSIX")
            df.timeZone = TimeZone.current
            df.dateFormat = "yyyy-MM-dd"
            return df.string(from: date)
        }
        
        private static func parseDate(from string: String) -> Date {
            let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty {
                return Date()
            }
            let df = DateFormatter()
            df.calendar = Calendar(identifier: .gregorian)
            df.locale = Locale(identifier: "en_US_POSIX")
            df.timeZone = TimeZone.current
            let formats = [
                "yyyy-MM-dd",
                "yyyy/MM/dd",
                "yyyy-M-d",
                "yyyy/M/d",
                "yyyy年M月d日",
                "yyyy年MM月dd日"
            ]
            for format in formats {
                df.dateFormat = format
                if let d = df.date(from: trimmed) {
                    return d
                }
            }
            if trimmed.count >= 10 {
                df.dateFormat = "yyyy-MM-dd"
                let prefix = String(trimmed.prefix(10))
                if let d = df.date(from: prefix) {
                    return d
                }
            }
            return Date()
        }
    }
    
    private struct AddTaskSheetView: View {
        let sheetTitle: String
        let actionTitle: String
        let assigneeChoices: [String]
        let initialAssignee: String
        let initialTaskName: String
        let initialPoints: Int
        let onClose: () -> Void
        let onSave: (String, Int, String) -> Void
        @State private var taskName = ""
        @State private var selectedPoints = 10
        @State private var selectedAssignee = ""
        
        private var canPickAssignee: Bool { !assigneeChoices.isEmpty }
        
        var body: some View {
            VStack(spacing: 0) {
                HStack {
                    Text(sheetTitle)
                        .font(.headline)
                        .foregroundStyle(.white)
                    Spacer()
                    Button("关闭") {
                        onClose()
                    }
                    .foregroundStyle(.white.opacity(0.85))
                }
                .padding(.horizontal, 16)
                .padding(.top, 14)
                
                VStack(alignment: .leading, spacing: 12) {
                    Text("谁来做")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.9))
                    
                    if canPickAssignee {
                        Menu {
                            ForEach(assigneeChoices, id: \.self) { name in
                                Button(name) {
                                    selectedAssignee = name
                                }
                            }
                        } label: {
                            HStack {
                                Text(selectedAssignee.isEmpty ? "选择成员" : selectedAssignee)
                                    .foregroundStyle(.white)
                                Spacer()
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.white.opacity(0.65))
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(Color.white.opacity(0.14))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                    } else {
                        Text("请先在「家庭成员」里添加成员")
                            .font(.subheadline)
                            .foregroundStyle(.orange.opacity(0.95))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(Color.orange.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    
                    TextField("家务名称", text: $taskName)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(Color.white.opacity(0.14))
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("积分：\(selectedPoints)")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.9))
                        
                        Picker("积分", selection: $selectedPoints) {
                            ForEach(1...100, id: \.self) { point in
                                Text("\(point)")
                                    .foregroundStyle(.white)
                            }
                        }
                        .pickerStyle(.wheel)
                        .frame(height: 120)
                        .clipped()
                    }
                }
                .padding(16)
                
                HStack(spacing: 12) {
                    Button("取消") {
                        onClose()
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.gray.opacity(0.35))
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    
                    Button(actionTitle) {
                        let trimmedName = taskName.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmedName.isEmpty else { return }
                        guard canPickAssignee, !selectedAssignee.isEmpty else { return }
                        onSave(trimmedName, selectedPoints, selectedAssignee)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.blue.opacity(0.9))
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .disabled(
                        taskName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                            || !canPickAssignee
                            || selectedAssignee.isEmpty
                    )
                }
                .padding(16)
            }
            .background(Color.black.opacity(0.95))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .onAppear {
                taskName = initialTaskName
                selectedPoints = initialPoints
                if assigneeChoices.contains(initialAssignee) {
                    selectedAssignee = initialAssignee
                } else if let first = assigneeChoices.first {
                    selectedAssignee = first
                } else {
                    selectedAssignee = ""
                }
            }
        }
    }
    
    private struct FireworkBurstView: View {
        let onFinished: () -> Void
        @State private var exploded = false
        private let colors: [Color] = [.yellow, .orange, .blue, .pink, .mint, .white]
        
        var body: some View {
            ZStack {
                ForEach(0..<8, id: \.self) { index in
                    let angle = Double(index) * 45.0
                    Circle()
                        .fill(colors[index % colors.count])
                        .frame(width: 6, height: 6)
                        .offset(
                            x: exploded ? CGFloat(cos(angle * .pi / 180.0) * 26) : 0,
                            y: exploded ? CGFloat(sin(angle * .pi / 180.0) * 26) : 0
                        )
                        .opacity(exploded ? 0 : 1)
                }
            }
            .frame(width: 60, height: 60)
            .onAppear {
                withAnimation(.easeOut(duration: 0.5)) {
                    exploded = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.52) {
                    onFinished()
                }
            }
        }
    }
    
    private var bottomBar: some View {
        HStack {
            Spacer()
            GeometryReader { geo in
                let fullWidth = geo.size.width
                let itemWidth = fullWidth / 3
                
                ZStack {
                    Capsule()
                        .fill(Color.gray.opacity(0.35))
                    
                    Capsule()
                        .fill(Color.white.opacity(0.2))
                        .frame(width: itemWidth - 5, height: 50)
                        .offset(x: bubbleOffset(itemWidth: itemWidth))
                    
                    HStack(spacing: 0) {
                        tabButton(.home, title: "主页", icon: "house.fill")
                        tabButton(.points, title: "积分", icon: "star.circle.fill")
                        tabButton(.settings, title: "设置", icon: "gearshape.fill")
                    }
                }
            }
            .frame(height: 53)
            .frame(maxWidth: 360)
            Spacer()
        }
        .padding(.top, 10)
        .padding(.bottom, 22)
        .background(Color.black)
        .animation(.spring(response: 0.28, dampingFraction: 0.8), value: selectedTab)
    }
    
    private func tabButton(_ tab: BottomTab, title: String, icon: String) -> some View {
        Button {
            selectedTab = tab
        } label: {
            VStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 20))
                Text(title)
                    .font(.caption)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(selectedTab == tab ? .white : .white.opacity(0.85))
        }
        .buttonStyle(.plain)
    }
    
    private func animateTaskCardFlip(to period: TimePeriod) {
        guard !isFlippingTaskCard else { return }
        isFlippingTaskCard = true
        
        withAnimation(.easeIn(duration: 0.18)) {
            taskCardRotation = 90
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            visiblePeriod = period
            taskCardRotation = -90
            
            withAnimation(.easeOut(duration: 0.2)) {
                taskCardRotation = 0
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                isFlippingTaskCard = false
            }
        }
    }
    
    private func bubbleOffset(itemWidth: CGFloat) -> CGFloat {
        (-itemWidth) + CGFloat(selectedTab.index) * itemWidth
    }
    
    private func periodButton(_ period: TimePeriod, title: String) -> some View {
        Button {
            selectedPeriod = period
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(selectedPeriod == period ? .white : .white.opacity(1))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            
        }
        .buttonStyle(.plain)
    }

    private func historyModeButton(_ mode: HistoryViewMode, title: String) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                historyViewMode = mode
            }
        } label: {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(historyViewMode == mode ? .black : .white.opacity(0.9))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(historyViewMode == mode ? Color.white.opacity(0.85) : Color.white.opacity(0.2))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
    
    private func periodBubbleOffset(itemWidth: CGFloat) -> CGFloat {
        (-itemWidth / 2) + CGFloat(selectedPeriod.index) * itemWidth
    }

    private enum BottomTab {
        case home, points, settings
        
        var index: Int {
            switch self {
            case .home:
                return 0
            case .points:
                return 1
            case .settings:
                return 2
            }
        }
    }
    
    private enum TimePeriod {
        case today, history
        
        var index: Int {
            switch self {
            case .today:
                return 0
            case .history:
                return 1
            }
        }
    }

    private enum HistoryViewMode {
        case byDate, byMember
    }
}

#Preview {
    ContentView()
}
