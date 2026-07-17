import Photos
import UIKit

@MainActor
final class SystemPhotoLibraryClient: PhotoLibraryClient {
    private let imageManager = PHCachingImageManager()

    func authorizationStatus() -> PhotoLibraryAuthorization {
        map(PHPhotoLibrary.authorizationStatus(for: .readWrite))
    }

    func requestAuthorization() async -> PhotoLibraryAuthorization {
        let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        return map(status)
    }

    func fetchOnThisDay(for date: Date, calendar: Calendar) async throws -> OnThisDaySnapshot {
        let mediaPredicate = NSPredicate(
            format: "%K == %d",
            #keyPath(PHAsset.mediaType),
            PHAssetMediaType.image.rawValue
        )

        let rangeOptions = PHFetchOptions()
        rangeOptions.predicate = mediaPredicate
        rangeOptions.sortDescriptors = [
            NSSortDescriptor(key: #keyPath(PHAsset.creationDate), ascending: true)
        ]
        rangeOptions.fetchLimit = 1

        let earliestResult = PHAsset.fetchAssets(with: rangeOptions)
        guard let earliestDate = earliestResult.firstObject?.creationDate else {
            return OnThisDaySnapshot(referenceDate: date, memories: [])
        }

        let referenceYear = calendar.component(.year, from: date)
        let earliestYear = calendar.component(.year, from: earliestDate)
        let intervals = OnThisDayQuery.dateIntervals(
            matching: date,
            from: earliestYear,
            before: referenceYear,
            calendar: calendar
        )
        guard !intervals.isEmpty else {
            return OnThisDaySnapshot(referenceDate: date, memories: [])
        }

        let datePredicates = intervals.map { interval in
            NSPredicate(
                format: "%K >= %@ AND %K < %@",
                #keyPath(PHAsset.creationDate),
                interval.start as NSDate,
                #keyPath(PHAsset.creationDate),
                interval.end as NSDate
            )
        }
        let options = PHFetchOptions()
        options.predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [
            mediaPredicate,
            NSCompoundPredicate(orPredicateWithSubpredicates: datePredicates)
        ])
        options.sortDescriptors = [
            NSSortDescriptor(key: #keyPath(PHAsset.creationDate), ascending: false)
        ]

        let result = PHAsset.fetchAssets(with: options)
        var assets: [PhotoAssetReference] = []
        assets.reserveCapacity(result.count)

        for index in 0..<result.count {
            let asset = result.object(at: index)
            assets.append(PhotoAssetReference(id: asset.localIdentifier, creationDate: asset.creationDate))
        }

        return OnThisDaySnapshot(
            referenceDate: date,
            memories: OnThisDayQuery.group(assets, calendar: calendar)
        )
    }

    func thumbnail(for assetID: String, targetSize: CGSize) async -> UIImage? {
        await requestImage(for: assetID, targetSize: targetSize, contentMode: .aspectFill, resizeMode: .fast)
    }

    func fullSizeImage(for assetID: String, targetSize: CGSize) async -> UIImage? {
        await requestImage(for: assetID, targetSize: targetSize, contentMode: .aspectFit, resizeMode: .exact)
    }

    private func requestImage(
        for assetID: String,
        targetSize: CGSize,
        contentMode: PHImageContentMode,
        resizeMode: PHImageRequestOptionsResizeMode
    ) async -> UIImage? {
        guard let asset = PHAsset.fetchAssets(
            withLocalIdentifiers: [assetID],
            options: nil
        ).firstObject else {
            return nil
        }

        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.resizeMode = resizeMode
        options.isNetworkAccessAllowed = true

        return await withCheckedContinuation { continuation in
            imageManager.requestImage(
                for: asset,
                targetSize: targetSize,
                contentMode: contentMode,
                options: options
            ) { image, info in
                let isDegraded = (info?[PHImageResultIsDegradedKey] as? Bool) == true
                guard !isDegraded else { return }
                continuation.resume(returning: image)
            }
        }
    }

    private func map(_ status: PHAuthorizationStatus) -> PhotoLibraryAuthorization {
        switch status {
        case .notDetermined:
            .notDetermined
        case .restricted:
            .restricted
        case .denied:
            .denied
        case .limited:
            .limited
        case .authorized:
            .authorized
        @unknown default:
            .denied
        }
    }
}
