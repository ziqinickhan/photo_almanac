import Testing
import UIKit
@testable import PhotoAlmanac

@MainActor
struct PhotoAlmanacTests {
    private let calendar = Calendar(identifier: .gregorian)

    @Test func startDoesNotFetchWithoutPermission() async {
        let client = TestPhotoLibraryClient(status: .notDetermined)
        let store = OnThisDayStore(client: client, referenceDate: date(2026, 7, 17))

        await store.start()

        #expect(store.authorization == .notDetermined)
        #expect(store.memories.isEmpty)
        #expect(client.fetchCallCount == 0)
    }

    @Test func requestingAccessLoadsMemories() async {
        let memories = [
            OnThisDayMemory(
                year: 2024,
                assets: [PhotoAssetReference(id: "trip", creationDate: date(2024, 7, 17))]
            )
        ]
        let client = TestPhotoLibraryClient(
            status: .notDetermined,
            requestedStatus: .authorized,
            snapshot: OnThisDaySnapshot(referenceDate: date(2026, 7, 17), memories: memories)
        )
        let store = OnThisDayStore(client: client, referenceDate: date(2026, 7, 17))

        await store.requestAccess()

        #expect(store.authorization == .authorized)
        #expect(store.memories == memories)
        #expect(store.photoCount == 1)
        #expect(client.fetchCallCount == 1)
    }

    @Test func deniedAccessDoesNotFetchLibrary() async {
        let client = TestPhotoLibraryClient(
            status: .notDetermined,
            requestedStatus: .denied
        )
        let store = OnThisDayStore(client: client, referenceDate: date(2026, 7, 17))

        await store.requestAccess()

        #expect(store.authorization == .denied)
        #expect(client.fetchCallCount == 0)
    }

    @Test func loadFailureProvidesRecoverableError() async {
        let client = TestPhotoLibraryClient(status: .authorized)
        client.shouldFailFetch = true
        let store = OnThisDayStore(client: client, referenceDate: date(2026, 7, 17))

        await store.start()

        #expect(store.errorMessage != nil)
        #expect(store.isLoading == false)
    }

    @Test func selectingDateKeepsReferenceYearAndReloads() async {
        let client = TestPhotoLibraryClient(status: .authorized)
        let store = OnThisDayStore(client: client, referenceDate: date(2026, 7, 17))

        await store.selectDate(date(2024, 12, 25), calendar: calendar)

        let components = calendar.dateComponents([.year, .month, .day], from: store.referenceDate)
        #expect(components == DateComponents(year: 2026, month: 12, day: 25))
        #expect(client.fetchCallCount == 1)
    }

    @Test func intervalsMatchPriorYearsButExcludeCurrentYear() {
        let intervals = OnThisDayQuery.dateIntervals(
            matching: date(2026, 7, 17),
            from: 2023,
            before: 2026,
            calendar: calendar
        )

        #expect(intervals.count == 3)
        #expect(calendar.dateComponents([.year, .month, .day], from: intervals[0].start).year == 2023)
        #expect(calendar.dateComponents([.year, .month, .day], from: intervals[2].start).year == 2025)
    }

    @Test func leapDayOnlyMatchesLeapYears() {
        let intervals = OnThisDayQuery.dateIntervals(
            matching: date(2024, 2, 29),
            from: 2019,
            before: 2024,
            calendar: calendar
        )

        #expect(intervals.count == 1)
        #expect(calendar.component(.year, from: intervals[0].start) == 2020)
    }

    @Test func memoriesGroupByNewestYearAndSortByTime() {
        let assets = [
            PhotoAssetReference(id: "late", creationDate: date(2022, 7, 17, hour: 18)),
            PhotoAssetReference(id: "newest", creationDate: date(2025, 7, 17, hour: 12)),
            PhotoAssetReference(id: "early", creationDate: date(2022, 7, 17, hour: 8))
        ]

        let memories = OnThisDayQuery.group(assets, calendar: calendar)

        #expect(memories.map(\.year) == [2025, 2022])
        #expect(memories[1].assets.map(\.id) == ["early", "late"])
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }
}

@MainActor
private final class TestPhotoLibraryClient: PhotoLibraryClient {
    var status: PhotoLibraryAuthorization
    var requestedStatus: PhotoLibraryAuthorization
    var snapshot: OnThisDaySnapshot
    var shouldFailFetch = false
    private(set) var fetchCallCount = 0

    init(
        status: PhotoLibraryAuthorization,
        requestedStatus: PhotoLibraryAuthorization? = nil,
        snapshot: OnThisDaySnapshot = OnThisDaySnapshot(referenceDate: .distantPast, memories: [])
    ) {
        self.status = status
        self.requestedStatus = requestedStatus ?? status
        self.snapshot = snapshot
    }

    func authorizationStatus() -> PhotoLibraryAuthorization {
        status
    }

    func requestAuthorization() async -> PhotoLibraryAuthorization {
        status = requestedStatus
        return status
    }

    func fetchOnThisDay(for date: Date, calendar: Calendar) async throws -> OnThisDaySnapshot {
        fetchCallCount += 1

        if shouldFailFetch {
            throw TestFailure()
        }

        return snapshot
    }

    func thumbnail(for assetID: String, targetSize: CGSize) async -> UIImage? {
        nil
    }

    func fullSizeImage(for assetID: String, targetSize: CGSize) async -> UIImage? {
        nil
    }
}

private struct TestFailure: Error {}
