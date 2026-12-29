import MapKit
import Observation

/// City search for the birth place, using Apple Maps.
@Observable
final class BirthPlaceSearch: NSObject, MKLocalSearchCompleterDelegate {
    var query = "" {
        didSet { completer.queryFragment = query }
    }

    private(set) var results: [MKLocalSearchCompletion] = []

    private let completer = MKLocalSearchCompleter()

    struct NotFound: LocalizedError {
        var errorDescription: String? { "Couldn't find that place. Try another nearby city." }
    }

    override init() {
        super.init()
        completer.resultTypes = .address
        completer.addressFilter = MKAddressFilter(including: .locality)
        completer.delegate = self
    }

    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        results = completer.results
    }

    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: any Error) {
        results = []
    }

    /// Looks up the coordinates and time zone of a search result.
    func place(for completion: MKLocalSearchCompletion) async throws -> BirthPlace {
        let response = try await MKLocalSearch(request: MKLocalSearch.Request(completion: completion)).start()
        guard let item = response.mapItems.first, let timeZone = item.timeZone else { throw NotFound() }
        let coordinate = item.location.coordinate
        return BirthPlace(
            name: item.addressRepresentations?.cityWithContext ?? item.name ?? completion.title,
            latitude: coordinate.latitude,
            longitude: coordinate.longitude,
            timeZoneID: timeZone.identifier
        )
    }
}
