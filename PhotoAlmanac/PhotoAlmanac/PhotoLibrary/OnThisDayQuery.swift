import Foundation

enum OnThisDayQuery {
    static func dateIntervals(
        matching referenceDate: Date,
        from earliestYear: Int,
        before endYear: Int,
        calendar: Calendar
    ) -> [DateInterval] {
        guard earliestYear < endYear else { return [] }

        let target = calendar.dateComponents([.month, .day], from: referenceDate)
        guard let month = target.month, let day = target.day else { return [] }

        return (earliestYear..<endYear).compactMap { year in
            var components = DateComponents()
            components.calendar = calendar
            components.timeZone = calendar.timeZone
            components.year = year
            components.month = month
            components.day = day

            guard
                let start = calendar.date(from: components),
                calendar.component(.month, from: start) == month,
                calendar.component(.day, from: start) == day,
                let end = calendar.date(byAdding: .day, value: 1, to: start)
            else {
                return nil
            }

            return DateInterval(start: start, end: end)
        }
    }

    static func group(
        _ assets: [PhotoAssetReference],
        calendar: Calendar
    ) -> [OnThisDayMemory] {
        let datedAssets = assets.compactMap { asset -> (Int, PhotoAssetReference)? in
            guard let date = asset.creationDate else { return nil }
            return (calendar.component(.year, from: date), asset)
        }
        let grouped = Dictionary(grouping: datedAssets) { $0.0 }

        return grouped
            .map { year, values in
                OnThisDayMemory(
                    year: year,
                    assets: values
                        .map { $0.1 }
                        .sorted { ($0.creationDate ?? .distantPast) < ($1.creationDate ?? .distantPast) }
                )
            }
            .sorted { $0.year > $1.year }
    }
}
