import CoreLocation
import Foundation

struct CapturedLocation: Sendable {
    let latitude: Double
    let longitude: Double
    let addressLabel: String?
}

final class LocationService: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private var continuation: CheckedContinuation<CapturedLocation?, Never>?
    private var timeoutWorkItem: DispatchWorkItem?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }

    func requestAuthorizationIfNeeded() {
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        }
    }

    func captureCurrentLocation(timeoutSeconds: Double = 3.0) async -> CapturedLocation? {
        let status = manager.authorizationStatus
        guard status == .authorizedWhenInUse || status == .authorizedAlways else {
            requestAuthorizationIfNeeded()
            return nil
        }

        if let existing = continuation {
            existing.resume(returning: nil)
            continuation = nil
        }

        return await withCheckedContinuation { cont in
            self.continuation = cont
            let timeout = DispatchWorkItem { [weak self] in
                self?.finish(with: nil)
            }
            self.timeoutWorkItem = timeout
            DispatchQueue.main.asyncAfter(deadline: .now() + timeoutSeconds, execute: timeout)
            self.manager.requestLocation()
        }
    }

    private func finish(with value: CapturedLocation?) {
        timeoutWorkItem?.cancel()
        timeoutWorkItem = nil
        guard let cont = continuation else { return }
        continuation = nil
        cont.resume(returning: value)
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else {
            finish(with: nil)
            return
        }
        let coord = location.coordinate
        let fallback = ExportFormatting.formatCoordinates(lat: coord.latitude, lon: coord.longitude)

        geocoder.reverseGeocodeLocation(location) { [weak self] placemarks, _ in
            guard let self = self else { return }
            if let placemark = placemarks?.first {
                let parts = [
                    placemark.thoroughfare,
                    placemark.locality,
                    placemark.administrativeArea
                ].compactMap { $0 }.filter { !$0.isEmpty }
                let label = parts.isEmpty ? fallback : parts.joined(separator: ", ")
                self.finish(with: CapturedLocation(latitude: coord.latitude, longitude: coord.longitude, addressLabel: label))
            } else {
                self.finish(with: CapturedLocation(latitude: coord.latitude, longitude: coord.longitude, addressLabel: fallback))
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        finish(with: nil)
    }
}
