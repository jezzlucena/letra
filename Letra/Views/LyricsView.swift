import SwiftUI

/// Displays a scrollable, time-synced list of lyrics with the current line highlighted.
struct LyricsView: View {
    let lines: [LyricLine]
    let currentLineIndex: Int?
    let currentLineProgress: CGFloat
    var onLineTapped: ((LyricLine) -> Void)?

    @State private var hasScrolledManually = false
    @State private var autoScrollResumeTask: Task<Void, Never>?

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 8) {
                    // Top padding so first line appears centered
                    Spacer()
                        .frame(height: 120)

                    ForEach(Array(lines.enumerated()), id: \.element.id) { index, line in
                        lyricLineView(line: line, index: index)
                            .id(line.id)
                    }

                    // Bottom padding so last line can scroll to center
                    Spacer()
                        .frame(height: 300)
                }
                .padding(.horizontal, 24)
            }
            .simultaneousGesture(
                DragGesture().onChanged { _ in
                    hasScrolledManually = true
                    // Resume auto-scroll after 3 seconds of no interaction
                    autoScrollResumeTask?.cancel()
                    autoScrollResumeTask = Task {
                        try? await Task.sleep(nanoseconds: 3_000_000_000)
                        if !Task.isCancelled {
                            hasScrolledManually = false
                        }
                    }
                }
            )
            .onChange(of: currentLineIndex) { _, newIndex in
                guard let index = newIndex, !hasScrolledManually else { return }
                let targetID = lines[index].id
                withAnimation(.easeInOut(duration: 0.3)) {
                    proxy.scrollTo(targetID, anchor: .center)
                }
            }
        }
    }

    @ViewBuilder
    private func lyricLineView(line: LyricLine, index: Int) -> some View {
        let isCurrent = index == currentLineIndex
        let isPast = currentLineIndex.map { index < $0 } ?? false

        HStack {
            Text(line.text)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundStyle(
                    .primary.opacity(
                        isCurrent
                            ? 0.45 + 0.55 * currentLineProgress
                            : (isPast ? 0.25 : 0.55)
                    )
                )
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 4)
                .contentShape(Rectangle())
                .onTapGesture { onLineTapped?(line) }
                .animation(.easeInOut(duration: 0.25), value: isCurrent)
        }
        .scaleEffect(
            isCurrent ? 0.9 + 0.1 * currentLineProgress : 0.9,
            anchor: .leading
        )
        .animation(.easeInOut(duration: 0.25), value: isCurrent)
    }
}
