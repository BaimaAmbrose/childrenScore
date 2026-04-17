import SwiftUI

struct HistoryByDateSectionView: View {
    let historyDays: [ContentView.HistoryDay]
    @Binding var openedRowID: String?
    let parseHistoryChoreLine: (String) -> (assignee: String, name: String, points: Int)
    let normalizeAssignee: (String) -> String
    let onDeleteDay: (UUID) -> Void

    var body: some View {
        ForEach(historyDays) { day in
            HistorySwipeRevealRow(
                rowID: day.id.uuidString,
                openedRowID: $openedRowID,
                showsEditAction: false,
                onEdit: {},
                onDelete: { onDeleteDay(day.id) }
            ) {
                historyDayCard(day)
            }
        }
    }

    private func historyDayCard(_ day: ContentView.HistoryDay) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(day.date)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.black)

            ForEach(Array(day.chores.enumerated()), id: \.offset) { _, chore in
                let parsed = parseHistoryChoreLine(chore)
                Text("• \(normalizeAssignee(parsed.assignee))：\(parsed.name) +\(parsed.points)")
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
}

private struct HistorySwipeRevealRow<Content: View>: View {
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
