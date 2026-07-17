import SwiftUI
import UIKit

struct ContentView: View {
    @State private var store: OnThisDayStore
    @Environment(\.openURL) private var openURL

    init() {
        let client = SystemPhotoLibraryClient()
        _store = State(initialValue: OnThisDayStore(client: client))
    }

    init(client: any PhotoLibraryClient, referenceDate: Date = .now) {
        _store = State(initialValue: OnThisDayStore(client: client, referenceDate: referenceDate))
    }

    var body: some View {
        NavigationStack {
            Group {
                if store.isLoading {
                    ProgressView("Finding today’s memories…")
                } else {
                    content
                }
            }
            .navigationTitle("Photo Almanac")
            .toolbar {
                if store.authorization.canRead {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            Task { await store.reload() }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                        }
                        .accessibilityLabel("Refresh memories")
                    }
                }
            }
        }
        .task {
            await store.start()
        }
    }

    @ViewBuilder
    private var content: some View {
        switch store.authorization {
        case .notDetermined:
            PhotoAccessIntroduction {
                Task { await store.requestAccess() }
            }
        case .denied, .restricted:
            ContentUnavailableView {
                Label("Photo Access Is Off", systemImage: "photo.badge.exclamationmark")
            } description: {
                Text("Allow access in Settings so Photo Almanac can find memories on this device.")
            } actions: {
                Button("Open Settings") {
                    guard let settingsURL = URL(string: UIApplication.openSettingsURLString) else { return }
                    openURL(settingsURL)
                }
                .buttonStyle(.borderedProminent)
            }
        case .limited, .authorized:
            OnThisDayView(store: store)
        }
    }
}

private struct PhotoAccessIntroduction: View {
    let requestAccess: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("Memories from your photo history", systemImage: "clock.arrow.circlepath")
        } description: {
            Text("Rediscover past days, places, and patterns. Your photos stay on your iPhone.")
        } actions: {
            Button("Allow Photo Access", action: requestAccess)
                .buttonStyle(.borderedProminent)
        }
    }
}

private struct OnThisDayView: View {
    let store: OnThisDayStore

    var body: some View {
        if let errorMessage = store.errorMessage {
            ContentUnavailableView {
                Label("Unable to Load Memories", systemImage: "exclamationmark.triangle")
            } description: {
                Text(errorMessage)
            } actions: {
                Button("Try Again") {
                    Task { await store.reload() }
                }
                .buttonStyle(.borderedProminent)
            }
        } else {
            ScrollView {
                LazyVStack(spacing: 24) {
                    TodayHeader(
                        date: store.referenceDate,
                        photoCount: store.photoCount,
                        yearCount: store.memories.count
                    )

                    if store.authorization == .limited {
                        Label("Memories use selected photos only", systemImage: "checkmark.circle")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    if store.memories.isEmpty {
                        ContentUnavailableView(
                            "Nothing from this day—yet",
                            systemImage: "calendar.badge.clock",
                            description: Text("When past photos match today’s date, their memories will appear here.")
                        )
                        .padding(.top, 28)
                    } else {
                        ForEach(store.memories) { memory in
                            MemoryYearCard(
                                memory: memory,
                                referenceDate: store.referenceDate,
                                client: store.client
                            )
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 32)
            }
        }
    }
}

private struct TodayHeader: View {
    let date: Date
    let photoCount: Int
    let yearCount: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("ON THIS DAY")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .tracking(1.4)

            Text(date.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                .font(.largeTitle.bold())

            if photoCount > 0 {
                Text("\(photoCount) \(photoCount == 1 ? "photo" : "photos") across \(yearCount) \(yearCount == 1 ? "year" : "years")")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }
}

private struct MemoryYearCard: View {
    let memory: OnThisDayMemory
    let referenceDate: Date
    let client: any PhotoLibraryClient

    private let columns = [
        GridItem(.flexible(), spacing: 4),
        GridItem(.flexible(), spacing: 4),
        GridItem(.flexible(), spacing: 4)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(String(memory.year))
                    .font(.title.bold())

                Spacer()

                Text(relativeYearLabel)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if let hero = memory.assets.first {
                PhotoThumbnailView(asset: hero, client: client)
                    .aspectRatio(16 / 10, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }

            if memory.assets.count > 1 {
                LazyVGrid(columns: columns, spacing: 4) {
                    ForEach(memory.assets.dropFirst()) { asset in
                        PhotoThumbnailView(asset: asset, client: client)
                            .aspectRatio(1, contentMode: .fit)
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    }
                }
            }
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var relativeYearLabel: String {
        let currentYear = Calendar.autoupdatingCurrent.component(.year, from: referenceDate)
        let difference = max(currentYear - memory.year, 1)
        return "\(difference) \(difference == 1 ? "year" : "years") ago"
    }
}

#Preview {
    ContentView()
}
