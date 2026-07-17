import CoreGraphics
import UIKit

enum PhotoLibraryAuthorization: Equatable {
    case notDetermined
    case restricted
    case denied
    case limited
    case authorized

    var canRead: Bool {
        self == .limited || self == .authorized
    }
}

struct PhotoAssetReference: Identifiable, Equatable, Sendable {
    let id: String
    let creationDate: Date?
}

struct OnThisDayMemory: Identifiable, Equatable, Sendable {
    var id: Int { year }

    let year: Int
    let assets: [PhotoAssetReference]
}

struct OnThisDaySnapshot: Equatable, Sendable {
    let referenceDate: Date
    let memories: [OnThisDayMemory]

    var photoCount: Int {
        memories.reduce(0) { $0 + $1.assets.count }
    }
}

@MainActor
protocol PhotoLibraryClient: AnyObject {
    func authorizationStatus() -> PhotoLibraryAuthorization
    func requestAuthorization() async -> PhotoLibraryAuthorization
    func fetchOnThisDay(for date: Date, calendar: Calendar) async throws -> OnThisDaySnapshot
    func thumbnail(for assetID: String, targetSize: CGSize) async -> UIImage?
    func fullSizeImage(for assetID: String, targetSize: CGSize) async -> UIImage?
}
