import CoreLocation

enum LocationOutcome: Equatable, Sendable {
    case found(GeoPoint)
    case denied
    /// No fix yet. A later update may still find one.
    case unavailable
}

protocol LocationProviding: Sendable {
    /// Asks for permission if needed. The location never leaves the phone.
    func updates() -> AsyncStream<LocationOutcome>
}

struct DeviceLocation: LocationProviding {
    func updates() -> AsyncStream<LocationOutcome> {
        AsyncStream { continuation in
            let task = Task {
                let session = CLServiceSession(authorization: .whenInUse)
                defer { withExtendedLifetime(session) {} }
                do {
                    for try await update in CLLocationUpdate.liveUpdates() {
                        if let location = update.location {
                            continuation.yield(.found(GeoPoint(
                                latitude: location.coordinate.latitude,
                                longitude: location.coordinate.longitude)))
                        } else if update.authorizationDenied || update.authorizationDeniedGlobally
                                    || update.authorizationRestricted {
                            continuation.yield(.denied)
                            break
                        } else if update.locationUnavailable {
                            continuation.yield(.unavailable)
                        }
                    }
                } catch {
                    continuation.yield(.unavailable)
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}
