import CoreLocation
import MapLibre
import SwiftUI
import UIKit

enum CityLayer: String, CaseIterable, Identifiable {
    case streets = "Ulice", territory = "Terytoria", companies = "Firmy", properties = "Lokale"
    case economy = "Gospodarka", safety = "Bezpieczeństwo", influence = "Wpływy", transport = "Transport"
    var id: String { rawValue }

    func detail(_ sector: Sector, world: World) -> String {
        let properties = world.properties.filter { $0.sector == sector.id }
        switch self {
        case .streets: return sector.name
        case .territory:
            let leader = world.organizations.max {
                $0.influence[sector.id, default: 0] < $1.influence[sector.id, default: 0]
            }
            return leader.flatMap { $0.influence[sector.id, default: 0] > 0 ? $0.name : nil } ?? "Otwarty"
        case .companies: return "\(properties.filter { $0.business != nil }.count) firm"
        case .properties: return "\(properties.filter { $0.owner == nil }.count) wolnych"
        case .economy: return "Popyt \(sector.demand)"
        case .safety: return "Bezpieczeństwo \(sector.safety)%"
        case .influence: return "Twoje wpływy \(world.player.influence[sector.id, default: 0])%"
        case .transport: return "\(Int(distanceToStation(sector))) m od dworca"
        }
    }

    func color(_ sector: Sector, world: World) -> Color {
        switch self {
        case .economy: return sector.demand >= 105 ? .green : gold
        case .safety: return sector.safety >= 75 ? .teal : .orange
        case .territory, .influence: return world.player.influence[sector.id, default: 0] >= 8 ? gold : .purple
        case .companies: return .cyan
        case .properties: return .orange
        case .transport: return .teal
        case .streets: return gold
        }
    }

    private func distanceToStation(_ sector: Sector) -> Double {
        CLLocation(latitude: sector.latitude, longitude: sector.longitude)
            .distance(from: CLLocation(latitude: 51.4092, longitude: 19.6819))
    }
}

struct StreetMap: UIViewRepresentable {
    let world: World
    let layer: CityLayer
    let onSelect: (Int) -> Void

    final class Coordinator: NSObject, MLNMapViewDelegate {
        var onSelect: (Int) -> Void
        var sectors: [Sector] = []
        var labels: [String] = []
        var layer: CityLayer?
        var items: [any MLNAnnotation] = []
        var identifiers: [ObjectIdentifier: Int] = [:]
        var colors: [ObjectIdentifier: UIColor] = [:]

        init(onSelect: @escaping (Int) -> Void) { self.onSelect = onSelect }

        func mapView(_ mapView: MLNMapView, alphaForShapeAnnotation annotation: MLNShape) -> CGFloat { 0.35 }

        func mapView(_ mapView: MLNMapView, strokeColorForShapeAnnotation annotation: MLNShape) -> UIColor {
            colors[ObjectIdentifier(annotation)] ?? .clear
        }

        func mapView(_ mapView: MLNMapView, fillColorForPolygonAnnotation annotation: MLNPolygon) -> UIColor {
            colors[ObjectIdentifier(annotation)] ?? .clear
        }

        func mapView(_ mapView: MLNMapView, didSelect annotation: any MLNAnnotation) {
            if let id = identifiers[ObjectIdentifier(annotation as AnyObject)] {
                onSelect(id)
                mapView.deselectAnnotation(annotation, animated: false)
            }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(onSelect: onSelect) }

    func makeUIView(context: Context) -> MLNMapView {
        let view = MLNMapView(frame: .zero, styleURL: URL(string: "https://tiles.openfreemap.org/styles/liberty"))
        view.delegate = context.coordinator
        view.setCenter(CLLocationCoordinate2D(latitude: 51.4079, longitude: 19.6875), zoomLevel: 12.2, animated: false)
        return view
    }

    func updateUIView(_ view: MLNMapView, context: Context) {
        let coordinator = context.coordinator
        coordinator.onSelect = onSelect
        let labels = world.sectors.map { layer.detail($0, world: world) }
        guard coordinator.sectors != world.sectors || coordinator.labels != labels || coordinator.layer != layer else { return }
        view.removeAnnotations(coordinator.items)
        coordinator.sectors = world.sectors
        coordinator.labels = labels
        coordinator.layer = layer
        coordinator.identifiers.removeAll()
        coordinator.colors.removeAll()
        coordinator.items.removeAll()
        for (sector, label) in zip(world.sectors, labels) {
            if layer != .streets {
                let latitudeRadius = Double(sector.radius) / 111_120
                let longitudeRadius = latitudeRadius / cos(sector.latitude * .pi / 180)
                let coordinates = (0...36).map { index in
                    let angle = Double(index) * .pi / 18
                    return CLLocationCoordinate2D(latitude: sector.latitude + sin(angle) * latitudeRadius,
                                                  longitude: sector.longitude + cos(angle) * longitudeRadius)
                }
                let outline = MLNPolygon(coordinates: coordinates, count: UInt(coordinates.count))
                coordinator.colors[ObjectIdentifier(outline)] = UIColor(layer.color(sector, world: world))
                coordinator.identifiers[ObjectIdentifier(outline)] = sector.id
                coordinator.items.append(outline)
            }
            let pin = MLNPointAnnotation()
            pin.coordinate = CLLocationCoordinate2D(latitude: sector.latitude, longitude: sector.longitude)
            pin.title = sector.name
            pin.subtitle = label
            coordinator.identifiers[ObjectIdentifier(pin)] = sector.id
            coordinator.items.append(pin)
        }
        view.addAnnotations(coordinator.items)
    }
}

struct StrategicMap: View {
    let world: World
    let layer: CityLayer
    let onSelect: (Int) -> Void

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            let longitudes = world.sectors.map(\.longitude)
            let latitudes = world.sectors.map(\.latitude)
            let west = min(19.65, longitudes.min() ?? 19.65)
            let east = max(19.73, longitudes.max() ?? 19.73)
            let south = min(51.393, latitudes.min() ?? 51.393)
            let north = max(51.419, latitudes.max() ?? 51.419)
            ZStack {
                charcoal
                Canvas { context, size in
                    var grid = Path()
                    for x in stride(from: CGFloat(12), to: size.width, by: 24) {
                        grid.move(to: CGPoint(x: x, y: 0))
                        grid.addLine(to: CGPoint(x: x, y: size.height))
                    }
                    for y in stride(from: CGFloat(12), to: size.height, by: 24) {
                        grid.move(to: CGPoint(x: 0, y: y))
                        grid.addLine(to: CGPoint(x: size.width, y: y))
                    }
                    context.stroke(grid, with: .color(.white.opacity(0.08)), lineWidth: 1)
                }
                .accessibilityHidden(true)
                ForEach(world.sectors) { sector in
                    let tint = layer.color(sector, world: world)
                    let diameter = CGFloat(sector.radius) / 17 + 28
                    Button {
                        onSelect(sector.id)
                    } label: {
                        Circle().fill(tint.opacity(0.23))
                            .overlay { Circle().stroke(tint, lineWidth: 1.5) }
                            .overlay { Image(systemName: sector.id == world.headquarters ? "flag.fill" : "building.2").foregroundStyle(tint) }
                            .frame(width: diameter, height: diameter)
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(sector.name)
                    .accessibilityHint(layer.detail(sector, world: world))
                    .position(
                        x: 30 + (width - 60) * CGFloat((sector.longitude - west) / (east - west)),
                        y: 28 + (height - 56) * CGFloat((north - sector.latitude) / (north - south))
                    )
                }
            }
        }
    }
}
