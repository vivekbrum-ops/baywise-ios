import Foundation

extension Place {
    var feeText: LocalizedStringResource {
        switch fee {
        case .paid: .placeFeePaid
        case .free: .placeFeeFree
        case nil: .placeFeeUnknown
        }
    }

    /// The council's or mapper's name, shown as it is.
    var title: String { name ?? String(localized: .placeUnnamed) }

    func feeIcon(_ icons: Theme.Icons) -> String {
        switch fee {
        case .paid: icons.paid
        case .free: icons.free
        case nil: icons.unknownCost
        }
    }
}
