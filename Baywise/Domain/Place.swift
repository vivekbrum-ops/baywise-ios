/// A car park. A `nil` value means not known.
struct Place: Hashable, Sendable, Identifiable {
    enum Fee: String, Sendable {
        case paid, free
    }

    let id: String
    let latitude: Double
    let longitude: Double
    /// `false` means probably public.
    let isSure: Bool
    var fee: Fee?
    var name: String?
    var operatorName: String?
    var spaces: Int?
    var maxStayMinutes: Int?
    var heightMetres: Double?
    var openingHours: String?
}
