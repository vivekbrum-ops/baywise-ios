import MapKit
import SwiftUI

/// `MKMapView`, because it groups thousands of pins and SwiftUI's `Map` does not.
struct ParkingMap: UIViewRepresentable {
    let places: [Place]
    let camera: CameraRequest?
    let selectedID: Place.ID?
    let showsUser: Bool
    /// Space covered by cards, so Apple's logo and legal link stay visible.
    let bottomInset: CGFloat
    let onSelect: (Place.ID?) -> Void

    private static let pin = "place"

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView()
        map.delegate = context.coordinator
        map.pointOfInterestFilter = .excludingAll
        map.register(MKMarkerAnnotationView.self, forAnnotationViewWithReuseIdentifier: Self.pin)
        // The whole United Kingdom, until we know where the user is.
        map.region = MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 55.4, longitude: -3.4),
            span: MKCoordinateSpan(latitudeDelta: 11, longitudeDelta: 10))
        return map
    }

    func updateUIView(_ map: MKMapView, context: Context) {
        let coordinator = context.coordinator
        coordinator.parent = self
        coordinator.theme = context.environment.theme
        map.showsUserLocation = showsUser
        map.layoutMargins.bottom = bottomInset

        coordinator.show(places, on: map)

        if let camera, camera.id != coordinator.cameraID {
            coordinator.cameraID = camera.id
            let center = CLLocationCoordinate2D(latitude: camera.center.latitude,
                                                longitude: camera.center.longitude)
            map.setRegion(MKCoordinateRegion(center: center, latitudinalMeters: 1500,
                                             longitudinalMeters: 1500),
                          animated: !context.environment.accessibilityReduceMotion)
        }
        if selectedID == nil {
            map.selectedAnnotations.forEach { map.deselectAnnotation($0, animated: false) }
        }
    }

    final class Annotation: MKPointAnnotation {
        let place: Place

        init(_ place: Place) {
            self.place = place
            super.init()
            coordinate = CLLocationCoordinate2D(latitude: place.latitude, longitude: place.longitude)
            title = place.title
        }
    }

    final class Coordinator: NSObject, MKMapViewDelegate {
        var parent: ParkingMap
        var theme = Theme.standard
        var cameraID: UUID?
        private var shown: [Place.ID: Annotation] = [:]
        private var drawnTheme: Theme?

        init(_ parent: ParkingMap) { self.parent = parent }

        /// Changes only what differs, so pins do not flicker.
        func show(_ places: [Place], on map: MKMapView) {
            let wanted = Dictionary(places.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            let restyle = drawnTheme != theme
            drawnTheme = theme

            let stale = shown.values.filter { restyle || wanted[$0.place.id] != $0.place }
            map.removeAnnotations(stale)
            stale.forEach { shown[$0.place.id] = nil }

            let new = wanted.values.filter { shown[$0.id] == nil }.map(Annotation.init)
            new.forEach { shown[$0.place.id] = $0 }
            map.addAnnotations(new)
        }

        func mapView(_ mapView: MKMapView, viewFor annotation: any MKAnnotation) -> MKAnnotationView? {
            if let cluster = annotation as? MKClusterAnnotation {
                let view = MKMarkerAnnotationView(annotation: cluster, reuseIdentifier: nil)
                view.markerTintColor = theme.colors.pin.fill.uiColor
                view.glyphTintColor = theme.colors.pin.glyph.uiColor
                view.glyphText = cluster.memberAnnotations.count.formatted()
                view.titleVisibility = .hidden
                view.subtitleVisibility = .hidden
                view.accessibilityLabel = String(localized: .mapClusterCount(cluster.memberAnnotations.count))
                return view
            }
            guard let annotation = annotation as? Annotation,
                  let view = mapView.dequeueReusableAnnotationView(
                      withIdentifier: ParkingMap.pin, for: annotation) as? MKMarkerAnnotationView
            else { return nil }

            let place = annotation.place
            let pin = theme.colors.pin
            view.clusteringIdentifier = ParkingMap.pin
            view.markerTintColor = (place.isSure ? pin.fill : pin.glyph).uiColor
            view.glyphTintColor = (place.isSure ? pin.glyph : pin.fill).uiColor
            view.glyphImage = UIImage(systemName: place.feeIcon(theme.icons))
            view.accessibilityLabel = [place.title, String(localized: place.feeText),
                                       place.isSure ? nil : String(localized: .placeUnsure)]
                .compactMap(\.self).formatted(.list(type: .and, width: .narrow))
            return view
        }

        func mapView(_ mapView: MKMapView, didSelect annotation: any MKAnnotation) {
            if let cluster = annotation as? MKClusterAnnotation {
                mapView.showAnnotations(cluster.memberAnnotations, animated: true)
            } else if let annotation = annotation as? Annotation {
                parent.onSelect(annotation.place.id)
            }
        }

        func mapView(_ mapView: MKMapView, didDeselect annotation: any MKAnnotation) {
            // Removing a pin also deselects it; only a tap on the map should close the card.
            guard let annotation = annotation as? Annotation,
                  shown[annotation.place.id] === annotation else { return }
            parent.onSelect(nil)
        }
    }
}
