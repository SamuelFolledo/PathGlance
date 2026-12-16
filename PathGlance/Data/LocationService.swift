import Foundation
import Combine
import CoreLocation
import WidgetKit

/// What the app asks of Core Location. `CLLocationManager` is the real one; a test puts
/// a stand-in here, so asking for permission or a fix never reaches the phone.
protocol LocationManaging: AnyObject {
    var delegate: CLLocationManagerDelegate? { get set }
    var desiredAccuracy: CLLocationAccuracy { get set }
    var authorizationStatus: CLAuthorizationStatus { get }
    var monitoredRegions: Set<CLRegion> { get }
    func requestWhenInUseAuthorization()
    func requestAlwaysAuthorization()
    func requestLocation()
    func startMonitoringSignificantLocationChanges()
    func startMonitoring(for region: CLRegion)
}

extension CLLocationManager: LocationManaging {}

/// Works out the nearest PATH station and shares it with the widgets.
///
/// With "Always" permission, iOS relaunches the app in the background when the phone
/// enters a station's region, so the lock screen follows you without opening the app.
final class LocationService: NSObject, ObservableObject, CLLocationManagerDelegate {
    static let shared = LocationService()

    @Published private(set) var station: Station? = SharedStore.autoStation
    @Published private(set) var authorization: CLAuthorizationStatus = .notDetermined
    /// The last good fix was nowhere near PATH, so no station was taken from it.
    @Published private(set) var isFarFromPath = false

    /// A fix older than this says where the phone was, not where it is.
    static let oldestFix: TimeInterval = 5 * 60

    private let manager: LocationManaging
    /// Whether the phone can watch for arrival at a station. Always true in a test.
    private let canMonitor: Bool

    private override convenience init() {
        self.init(
            manager: CLLocationManager(),
            canMonitor: CLLocationManager.isMonitoringAvailable(for: CLCircularRegion.self)
        )
    }

    init(manager: LocationManaging, canMonitor: Bool = true) {
        self.manager = manager
        self.canMonitor = canMonitor
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        authorization = manager.authorizationStatus
    }

    func start() {
        switch manager.authorizationStatus {
        case .authorizedAlways:
            monitorStations()
            manager.startMonitoringSignificantLocationChanges()
            manager.requestLocation()
        case .authorizedWhenInUse:
            manager.requestLocation()
        default:
            break
        }
    }

    /// First call asks for "While Using", the next one asks to upgrade to "Always".
    func requestPermission() {
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse:
            manager.requestAlwaysAuthorization()
        default:
            break
        }
    }

    func refresh() {
        let status = manager.authorizationStatus
        if status == .authorizedAlways || status == .authorizedWhenInUse {
            manager.requestLocation()
        }
    }

    private func monitorStations() {
        guard canMonitor else { return }
        let existing = Set(manager.monitoredRegions.map(\.identifier))
        for station in Station.allCases where !existing.contains(station.rawValue) {
            let region = CLCircularRegion(
                center: CLLocationCoordinate2D(
                    latitude: station.latitude,
                    longitude: station.longitude
                ),
                radius: 200,
                identifier: station.rawValue
            )
            region.notifyOnEntry = true
            region.notifyOnExit = false
            manager.startMonitoring(for: region)
        }
    }

    private func update(to newStation: Station) {
        let changed = SharedStore.autoStation != newStation
        SharedStore.setAutoStation(newStation)
        station = newStation
        if changed {
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    // MARK: CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorization = self.manager.authorizationStatus
        start()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        // A fix that is old, or too rough to tell one station from the next, changes
        // nothing: the last station found stays.
        guard Date().timeIntervalSince(location.timestamp) <= LocationService.oldestFix,
              location.horizontalAccuracy >= 0, location.horizontalAccuracy <= Station.roughestFix else { return }
        let here = location.coordinate
        if let station = Station.near(
            latitude: here.latitude,
            longitude: here.longitude,
            accuracy: location.horizontalAccuracy
        ) {
            isFarFromPath = false
            update(to: station)
        } else {
            isFarFromPath = true
        }
    }

    func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
        if let station = Station(rawValue: region.identifier) {
            isFarFromPath = false
            update(to: station)
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Keep the last known station; the widget falls back to it.
    }
}
