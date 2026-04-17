//
//  PointsView.swift
//  childrenScore
//

import SwiftUI

struct MemberScore: Identifiable {
    let id = UUID()
    let name: String
    let score: Int
}

struct PointsView: View {
    let members: [MemberScore]
    let historyDays: [ContentView.HistoryDay]
    @State private var selectedPeriod: PeriodType = .day
    
    private var periodMembers: [MemberScore] {
        members
            .map { member in
                MemberScore(name: member.name, score: score(for: member, period: selectedPeriod))
            }
            .sorted { $0.score > $1.score }
    }

    private var groupedTasks: [TaskPeriodGroup] {
        let calendar = Self.groupingCalendar
        var buckets: [String: TaskPeriodGroup] = [:]

        let sortedDays = historyDays.sorted {
            timestamp(from: $0.date) > timestamp(from: $1.date)
        }

        for day in sortedDays {
            guard let date = parseDate(day.date) else { continue }
            let keyInfo = periodKeyAndTitle(for: date, period: selectedPeriod, calendar: calendar)
            let lines = day.chores
                .map(parseHistoryChoreLine)
                .map { parsed in
                    "• \(parsed.assignee)：\(parsed.name) +\(parsed.points)"
                }

            if var existing = buckets[keyInfo.key] {
                existing.items.append(contentsOf: lines)
                buckets[keyInfo.key] = existing
            } else {
                buckets[keyInfo.key] = TaskPeriodGroup(
                    sortDate: keyInfo.sortDate,
                    title: keyInfo.title,
                    items: lines
                )
            }
        }

        return buckets.values.sorted { $0.sortDate > $1.sortDate }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("家务积分")
                .font(.title2.bold())
                .foregroundStyle(.white)
            Text("以主页「以往」记录汇总积分从高到低")
                .font(.subheadline)
                .foregroundStyle(.gray)
            
            periodSwitchBar
            
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("成员排行")
                        .font(.headline)
                        .foregroundStyle(.white.opacity(0.9))

                    ForEach(Array(periodMembers.enumerated()), id: \.element.id) { index, member in
                        rankingRow(rank: index + 1, member: member)
                    }

                    Text("任务记录")
                        .font(.headline)
                        .foregroundStyle(.white.opacity(0.9))
                        .padding(.top, 6)

                    if groupedTasks.isEmpty {
                        Text("暂无历史任务")
                            .font(.subheadline)
                            .foregroundStyle(.gray)
                            .padding(.vertical, 6)
                    } else {
                        ForEach(groupedTasks) { group in
                            groupedTaskCard(group)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(20)
        .background(Color.black.ignoresSafeArea())
    }
    
    private var periodSwitchBar: some View {
        HStack(spacing: 10) {
            ForEach(PeriodType.allCases, id: \.self) { period in
                Button {
                    selectedPeriod = period
                } label: {
                    Text(period.rawValue)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(selectedPeriod == period ? .black : .white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(selectedPeriod == period ? Color.white.opacity(0.85) : Color.gray.opacity(0.35))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }
    
    private func score(for member: MemberScore, period: PeriodType) -> Int {
        _ = period
        // 以主页「以往」页面的历史积分为唯一来源，避免出现换算差异
        return member.score
    }
    
    private func rankingRow(rank: Int, member: MemberScore) -> some View {
        HStack(spacing: 12) {
            Text("\(rank)")
                .font(.headline)
                .frame(width: 28, height: 28)
                .background(rankBackground(rank))
                .clipShape(Circle())
            
            VStack(alignment: .leading, spacing: 4) {
                Text(member.name)
                    .fontWeight(.semibold)
                    .foregroundStyle(.black)
                Text("家庭成员")
                    .font(.caption)
                    .foregroundStyle(.black.opacity(0.7))
            }
            Spacer()
            Text("\(member.score) 分")
                .font(.headline)
                .foregroundStyle(.blue)
        }
        .padding()
        .background(Color.white.opacity(0.7))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func groupedTaskCard(_ group: TaskPeriodGroup) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(group.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.black)

            ForEach(Array(group.items.enumerated()), id: \.offset) { _, item in
                Text(item)
                    .font(.subheadline)
                    .foregroundStyle(.black.opacity(0.82))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color.white.opacity(0.7))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
    
    private func rankBackground(_ rank: Int) -> Color {
        switch rank {
        case 1:
            return .yellow.opacity(0.35)
        case 2:
            return .gray.opacity(0.3)
        case 3:
            return .orange.opacity(0.3)
        default:
            return .blue.opacity(0.15)
        }
    }
    
    private enum PeriodType: String, CaseIterable {
        case year = "年"
        case month = "月"
        case week = "周"
        case day = "日"
        
        var title: String { rawValue }
    }

    private struct TaskPeriodGroup: Identifiable {
        let id = UUID()
        let sortDate: Date
        let title: String
        var items: [String]
    }

    private struct ParsedChore {
        let assignee: String
        let name: String
        let points: Int
    }

    private static let groupingCalendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "zh_CN")
        calendar.timeZone = TimeZone.current
        calendar.firstWeekday = 2
        return calendar
    }()

    private func timestamp(from dateString: String) -> TimeInterval {
        parseDate(dateString)?.timeIntervalSince1970 ?? .leastNormalMagnitude
    }

    private func parseDate(_ dateString: String) -> Date? {
        let trimmed = dateString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let formats = [
            "yyyy-MM-dd",
            "yyyy/M/d",
            "yyyy/M/dd",
            "yyyy/MM/d",
            "yyyy/MM/dd",
            "yyyy年M月d日",
            "yyyy年MM月dd日"
        ]

        for format in formats {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "zh_CN")
            formatter.calendar = Self.groupingCalendar
            formatter.timeZone = TimeZone.current
            formatter.dateFormat = format
            if let date = formatter.date(from: trimmed) {
                return date
            }
        }

        if trimmed.count >= 10 {
            let prefix = String(trimmed.prefix(10))
            let fallback = DateFormatter()
            fallback.locale = Locale(identifier: "zh_CN")
            fallback.calendar = Self.groupingCalendar
            fallback.timeZone = TimeZone.current
            fallback.dateFormat = "yyyy-MM-dd"
            return fallback.date(from: prefix)
        }

        return nil
    }

    private func parseHistoryChoreLine(_ line: String) -> ParsedChore {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return ParsedChore(assignee: "未分配", name: "未命名任务", points: 0)
        }

        let parts = trimmed.components(separatedBy: "：")
        if parts.count >= 2 {
            let assigneeRaw = parts[0].trimmingCharacters(in: .whitespacesAndNewlines)
            let rightPart = parts.dropFirst().joined(separator: "：").trimmingCharacters(in: .whitespacesAndNewlines)
            let (name, points) = parseTaskNameAndPoints(from: rightPart)
            return ParsedChore(
                assignee: assigneeRaw.isEmpty ? "未分配" : assigneeRaw,
                name: name,
                points: points
            )
        }

        let (name, points) = parseTaskNameAndPoints(from: trimmed)
        return ParsedChore(assignee: "未分配", name: name, points: points)
    }

    private func parseTaskNameAndPoints(from source: String) -> (String, Int) {
        let trimmed = source.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return ("未命名任务", 0) }

        if let plusIndex = trimmed.lastIndex(of: "+") {
            let name = String(trimmed[..<plusIndex]).trimmingCharacters(in: .whitespacesAndNewlines)
            let pointsRaw = String(trimmed[trimmed.index(after: plusIndex)...]).trimmingCharacters(in: .whitespacesAndNewlines)
            if let points = Int(pointsRaw) {
                return (name.isEmpty ? "未命名任务" : name, points)
            }
        }

        return (trimmed, 0)
    }

    private func periodKeyAndTitle(for date: Date, period: PeriodType, calendar: Calendar) -> (key: String, title: String, sortDate: Date) {
        switch period {
        case .day:
            let dayStart = calendar.startOfDay(for: date)
            return (dateKey(dayStart, format: "yyyy-MM-dd"), dateTitle(dayStart, format: "yyyy-MM-dd"), dayStart)
        case .month:
            let components = calendar.dateComponents([.year, .month], from: date)
            let monthStart = calendar.date(from: components) ?? date
            return (dateKey(monthStart, format: "yyyy-MM"), dateTitle(monthStart, format: "yyyy年M月"), monthStart)
        case .week:
            let weekStart = calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? date
            let weekEnd = calendar.date(byAdding: .day, value: 6, to: weekStart) ?? weekStart
            let title = "\(dateTitle(weekStart, format: "yyyy-MM-dd")) - \(dateTitle(weekEnd, format: "yyyy-MM-dd"))"
            return (dateKey(weekStart, format: "yyyy-'W'ww"), title, weekStart)
        case .year:
            let yearComponents = calendar.dateComponents([.year], from: date)
            let yearStart = calendar.date(from: yearComponents) ?? date
            let yearEnd = calendar.date(byAdding: DateComponents(year: 1, day: -1), to: yearStart) ?? yearStart
            let title = "\(dateTitle(yearStart, format: "yyyy-MM-dd")) - \(dateTitle(yearEnd, format: "yyyy-MM-dd"))"
            return (dateKey(yearStart, format: "yyyy"), title, yearStart)
        }
    }

    private func dateTitle(_ date: Date, format: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.calendar = Self.groupingCalendar
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = format
        return formatter.string(from: date)
    }

    private func dateKey(_ date: Date, format: String) -> String {
        dateTitle(date, format: format)
    }
}

#Preview {
    PointsView(
        members: [
            .init(name: "小明", score: 160),
            .init(name: "小红", score: 140),
            .init(name: "小刚", score: 120)
        ],
        historyDays: [
            .init(date: "2026-04-13", chores: ["小明：浇花 +5", "小红：洗碗 +12", "小刚：收拾书桌 +9"]),
            .init(date: "2026-04-12", chores: ["小美：整理玩具 +10", "小明：擦餐桌 +6"]),
            .init(date: "2026-04-11", chores: ["小红：倒垃圾 +8", "小美：叠衣服 +7", "小明：扫地 +10"])
        ]
    )
}
