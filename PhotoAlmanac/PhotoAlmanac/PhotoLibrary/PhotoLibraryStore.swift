import Foundation
import Observation

@MainActor
@Observable
final class OnThisDayStore {
    let client: any PhotoLibraryClient
    private(set) var referenceDate: Date
    private(set) var authorization: PhotoLibraryAuthorization
    private(set) var memories: [OnThisDayMemory] = []
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    init(client: any PhotoLibraryClient, referenceDate: Date = .now) {
        self.client = client
        self.referenceDate = referenceDate
        authorization = client.authorizationStatus()
    }

    var photoCount: Int {
        memories.reduce(0) { $0 + $1.assets.count }
    }

    func start() async {
        authorization = client.authorizationStatus()
        if authorization.canRead {
            await reload()
        }
    }

    func requestAccess() async {
        isLoading = true
        authorization = await client.requestAuthorization()
        isLoading = false

        if authorization.canRead {
            await reload()
        }
    }

    func reload() async {
        guard authorization.canRead else { return }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let snapshot = try await client.fetchOnThisDay(
                for: referenceDate,
                calendar: .autoupdatingCurrent
            )
            memories = snapshot.memories
        } catch {
            errorMessage = "Photo Almanac couldn’t load today’s memories. Please try again."
        }
    }

    func selectDate(_ date: Date, calendar: Calendar = .autoupdatingCurrent) async {
        let selected = calendar.dateComponents([.month, .day], from: date)
        let referenceYear = calendar.component(.year, from: referenceDate)
        guard let normalizedDate = calendar.date(
            from: DateComponents(year: referenceYear, month: selected.month, day: selected.day)
        ) else { return }

        referenceDate = normalizedDate
        await reload()
    }
}
