import Foundation
import CoreLocation
import Combine

class LocationManager: NSObject, ObservableObject {
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var lastLocation: CLLocation?
    
    private let locationManager = CLLocationManager()
    private var locationCompletion: ((Result<CLLocation, Error>) -> Void)?
    
    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
    }
    
    func requestPermission() {
        locationManager.requestWhenInUseAuthorization()
    }
    
    func requestLocation(completion: @escaping (Result<CLLocation, Error>) -> Void) {
        locationCompletion = completion
        
        // Check authorization status
        let status = locationManager.authorizationStatus
        
        switch status {
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
            // Will retry after authorization
            
        case .restricted, .denied:
            completion(.failure(LocationError.permissionDenied))
            
        case .authorizedWhenInUse, .authorizedAlways:
            // Try to get cached location first
            if let location = locationManager.location,
               Date().timeIntervalSince(location.timestamp) < 600 { // Less than 10 minutes old
                completion(.success(location))
                locationCompletion = nil
            } else {
                // Request new location
                locationManager.requestLocation()
            }
            
        @unknown default:
            completion(.failure(LocationError.unknown))
        }
    }
}

// MARK: - CLLocationManagerDelegate
extension LocationManager: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        
        lastLocation = location
        locationCompletion?(.success(location))
        locationCompletion = nil
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        locationCompletion?(.failure(error))
        locationCompletion = nil
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        
        // If just authorized, retry location request
        if manager.authorizationStatus == .authorizedWhenInUse ||
           manager.authorizationStatus == .authorizedAlways {
            if locationCompletion != nil {
                manager.requestLocation()
            }
        }
    }
}

// MARK: - Location Error
enum LocationError: LocalizedError {
    case permissionDenied
    case unknown
    
    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            return "Location permission denied. Please enable in Settings."
        case .unknown:
            return "Unknown location error"
        }
    }
}
