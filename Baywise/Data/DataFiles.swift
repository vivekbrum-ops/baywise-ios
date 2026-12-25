import Foundation

/// The newest `format` this app can read.
let supportedDataFormat = 1

struct FormatHeader: Decodable {
    let format: Int
}

struct DataIndex: Decodable, Sendable {
    let grid: Grid
    /// Square ID to file hash.
    let areas: [String: String]
    let licence: String?
    let sources: [String: Source]?

    struct Source: Decodable, Sendable {
        let credit: String?
    }
}

/// Who the data comes from. The licences require the app to show it.
struct DataCredits: Equatable, Sendable {
    let sources: [String]
    let licence: String?
}

struct AreaFile: Decodable {
    let places: [Place]

    private enum Keys: String, CodingKey { case places }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: Keys.self)
        places = try container.decode([Lossy].self, forKey: .places).compactMap(\.place)
    }

    /// One place, or `nil` if its required values are missing.
    private struct Lossy: Decodable {
        let place: Place?

        private enum Keys: String, CodingKey {
            case id, lat, lng, sure, fee, name, `operator`, spaces, maxStay, height, hours
        }

        init(from decoder: any Decoder) {
            guard let c = try? decoder.container(keyedBy: Keys.self),
                  let id = try? c.decode(String.self, forKey: .id),
                  let latitude = try? c.decode(Double.self, forKey: .lat),
                  let longitude = try? c.decode(Double.self, forKey: .lng),
                  let isSure = try? c.decode(Bool.self, forKey: .sure)
            else {
                place = nil
                return
            }
            place = Place(
                id: id, latitude: latitude, longitude: longitude, isSure: isSure,
                fee: (try? c.decode(String.self, forKey: .fee)).flatMap(Place.Fee.init),
                name: try? c.decode(String.self, forKey: .name),
                operatorName: try? c.decode(String.self, forKey: .operator),
                spaces: try? c.decode(Int.self, forKey: .spaces),
                maxStayMinutes: try? c.decode(Int.self, forKey: .maxStay),
                heightMetres: try? c.decode(Double.self, forKey: .height),
                openingHours: try? c.decode(String.self, forKey: .hours))
        }
    }
}
