import SwiftUI

enum SortAlgorithm: String, CaseIterable, Identifiable {
    case bubble = "Bubble"
    case insertion = "Insertion"
    case selection = "Selection"

    var id: String { rawValue }
}

struct ContentView: View {
    @State private var values: [Int] = Self.randomArray()
    @State private var activeIndices: Set<Int> = []
    @State private var sortedIndices: Set<Int> = []

    @State private var algorithm: SortAlgorithm = .bubble
    @State private var speed: Double = 0.06
    @State private var comparisons = 0
    @State private var swaps = 0
    @State private var isRunning = false
    @State private var runTask: Task<Void, Never>?

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Picker("Algorithm", selection: $algorithm) {
                    ForEach(SortAlgorithm.allCases) { algo in
                        Text(algo.rawValue).tag(algo)
                    }
                }
                .pickerStyle(.segmented)
                .disabled(isRunning)

                HStack {
                    MetricPill(title: "Comparisons", value: "\(comparisons)")
                    MetricPill(title: "Swaps", value: "\(swaps)")
                    MetricPill(title: "Bars", value: "\(values.count)")
                }

                GeometryReader { proxy in
                    let count = CGFloat(values.count)
                    let spacing: CGFloat = 3
                    let barWidth = max(2, (proxy.size.width - spacing * (count - 1)) / count)
                    let maxVal = CGFloat(values.max() ?? 100)

                    HStack(alignment: .bottom, spacing: spacing) {
                        ForEach(values.indices, id: \.self) { index in
                            let heightRatio = CGFloat(values[index]) / maxVal
                            RoundedRectangle(cornerRadius: 4)
                                .fill(barColor(for: index))
                                .frame(
                                    width: barWidth,
                                    height: max(8, proxy.size.height * heightRatio)
                                )
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                }
                .frame(height: 280)
                .padding()
                .background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 16))

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Step Delay")
                            .font(.subheadline.weight(.medium))
                        Spacer()
                        Text("\(Int(speed * 1000)) ms")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $speed, in: 0.01...0.25)
                        .disabled(isRunning)
                }

                HStack(spacing: 12) {
                    Button {
                        shuffle()
                    } label: {
                        Label("Shuffle", systemImage: "shuffle")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .disabled(isRunning)

                    Button {
                        if isRunning {
                            stopSorting()
                        } else {
                            startSorting()
                        }
                    } label: {
                        Label(
                            isRunning ? "Stop" : "Run Sort",
                            systemImage: isRunning ? "stop.fill" : "play.fill"
                        )
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding()
            .navigationTitle("SortCraft")
        }
    }

    private func barColor(for index: Int) -> Color {
        if activeIndices.contains(index) { return .orange }
        if sortedIndices.contains(index) { return .green }
        return .blue
    }

    private func shuffle() {
        runTask?.cancel()
        isRunning = false
        comparisons = 0
        swaps = 0
        activeIndices.removeAll()
        sortedIndices.removeAll()
        values = Self.randomArray()
    }

    private func stopSorting() {
        runTask?.cancel()
        isRunning = false
        activeIndices.removeAll()
    }

    private func startSorting() {
        isRunning = true
        comparisons = 0
        swaps = 0
        sortedIndices.removeAll()

        runTask = Task {
            switch algorithm {
            case .bubble:
                await bubbleSort()
            case .insertion:
                await insertionSort()
            case .selection:
                await selectionSort()
            }

            if !Task.isCancelled {
                sortedIndices = Set(values.indices)
            }
            activeIndices.removeAll()
            isRunning = false
        }
    }

    private func pause() async {
        let nanos = UInt64(speed * 1_000_000_000)
        try? await Task.sleep(nanoseconds: nanos)
    }

    private func bubbleSort() async {
        let n = values.count
        guard n > 1 else { return }

        for i in 0..<(n - 1) {
            for j in 0..<(n - 1 - i) {
                if Task.isCancelled { return }
                activeIndices = [j, j + 1]
                comparisons += 1

                if values[j] > values[j + 1] {
                    values.swapAt(j, j + 1)
                    swaps += 1
                }
                await pause()
            }
            sortedIndices.insert(n - 1 - i)
        }
    }

    private func insertionSort() async {
        let n = values.count
        guard n > 1 else { return }

        for i in 1..<n {
            var j = i
            while j > 0 {
                if Task.isCancelled { return }
                activeIndices = [j - 1, j]
                comparisons += 1

                if values[j - 1] > values[j] {
                    values.swapAt(j - 1, j)
                    swaps += 1
                    j -= 1
                    await pause()
                } else {
                    break
                }
            }
        }
    }

    private func selectionSort() async {
        let n = values.count
        guard n > 1 else { return }

        for i in 0..<(n - 1) {
            var minIndex = i
            for j in (i + 1)..<n {
                if Task.isCancelled { return }
                activeIndices = [minIndex, j]
                comparisons += 1
                if values[j] < values[minIndex] {
                    minIndex = j
                }
                await pause()
            }
            if minIndex != i {
                values.swapAt(i, minIndex)
                swaps += 1
            }
            sortedIndices.insert(i)
        }
    }

    private static func randomArray(count: Int = 28) -> [Int] {
        (0..<count).map { _ in Int.random(in: 15...100) }
    }
}

private struct MetricPill: View {
    let title: String
    let value: String

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.headline.monospacedDigit())
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
    }
}

#Preview {
    ContentView()
}
