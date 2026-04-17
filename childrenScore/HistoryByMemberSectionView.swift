import SwiftUI

struct HistoryMemberEntry {
    let id = UUID()
    let dayID: UUID
    let sourceLine: String
    let date: String
    let choreText: String
}

struct HistoryMemberGroup: Identifiable {
    let id = UUID()
    let memberName: String
    let entries: [HistoryMemberEntry]
}

struct HistoryByMemberSectionView: View {
    let groups: [HistoryMemberGroup]
    @Binding var openedRowID: String?
    let onEditGroup: (HistoryMemberGroup) -> Void
    let onDeleteGroup: (HistoryMemberGroup) -> Void

    var body: some View {
        ForEach(groups) { group in
            HistoryMemberSwipeRevealRow(
                rowID: group.id.uuidString,
                openedRowID: $openedRowID,
                onEdit: { onEditGroup(group) },
                onDelete: { onDeleteGroup(group) }
            ) {
                historyMemberCard(group)
            }
        }
    }

    private func historyMemberCard(_ group: HistoryMemberGroup) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(group.memberName)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.black)

            ForEach(Array(group.entries.enumerated()), id: \.offset) { _, entry in
                Text("• \(entry.date)：\(entry.choreText)")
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

private struct HistoryMemberSwipeRevealRow<Content: View>: View {
    let rowID: String
    @Binding var openedRowID: String?
    let onEdit: () -> Void
    let onDelete: () -> Void
    @ViewBuilder let content: () -> Content

    @State private var settledOffset: CGFloat = 0
    @GestureState private var dragOffset: CGFloat = 0

    private let actionWidth: CGFloat = 56
    private var maxReveal: CGFloat { actionWidth * 2 + 24 }

    var body: some View {
        ZStack(alignment: .trailing) {
            HStack(spacing: 8) {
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
