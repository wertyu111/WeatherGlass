import Foundation
import CoreLocation
import SwiftUI

enum LocationError: LocalizedError {
    case denied
    case unavailable

    var errorDescription: String? {
        switch self {
        case .denied: return "没给定位权限"
        case .unavailable: return "拿不到位置"
        }
    }
}

enum AdviceState {
    case idle, loading, ready
    case failed(String)
}

@MainActor
final class LocationProvider: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var continuation: CheckedContinuation<CLLocation, Error>?

    override init() {
        super.init()
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        manager.delegate = self
    }

    func currentLocation() async throws -> CLLocation {
        try await withCheckedThrowingContinuation { cont in
            self.continuation = cont
            switch manager.authorizationStatus {
            case .notDetermined:
                manager.requestWhenInUseAuthorization()
            case .authorizedWhenInUse, .authorizedAlways:
                manager.requestLocation()
            default:
                self.finish(.failure(LocationError.denied))
            }
        }
    }

    private func finish(_ result: Result<CLLocation, Error>) {
        guard let cont = continuation else { return }
        continuation = nil
        cont.resume(with: result)
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            switch status {
            case .authorizedWhenInUse, .authorizedAlways:
                manager.requestLocation()
            case .denied, .restricted:
                self.finish(.failure(LocationError.denied))
            default:
                break
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let first = locations.first
        Task { @MainActor in
            if let first { self.finish(.success(first)) }
            else { self.finish(.failure(LocationError.unavailable)) }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in self.finish(.failure(error)) }
    }
}

@MainActor
final class WeatherStore: ObservableObject {
    @Published var place = "定位中…"
    @Published var forecast: Forecast?
    @Published var advice = ""
    @Published var adviceState: AdviceState = .idle
    @Published var errorMessage: String?
    @Published var loading = false
    @Published var aiLoading = false
    @Published var query = ""

    private let locator = LocationProvider()
    private var started = false

    func start() {
        guard !started else { return }
        started = true
        Task { await refreshFromLocation() }
    }

    func refreshFromLocation() async {
        loading = true
        errorMessage = nil
        do {
            let loc = try await locator.currentLocation()
            let placemarks = try? await CLGeocoder().reverseGeocodeLocation(loc)
            let pm = placemarks?.first
            place = pm?.locality ?? pm?.administrativeArea ?? "当前位置"
            try await loadForecast(lat: loc.coordinate.latitude, lon: loc.coordinate.longitude)
        } catch {
            loading = false
            await search("北京")
            if forecast == nil { errorMessage = "定位失败：\(error.localizedDescription)" }
        }
    }

    func search(_ name: String) async {
        let q = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return }
        loading = true
        errorMessage = nil
        do {
            guard let hit = try await WeatherService.geocode(q) else {
                errorMessage = "没找到这个城市，换个名字试试？"
                loading = false
                return
            }
            place = hit.name
            try await loadForecast(lat: hit.latitude, lon: hit.longitude)
        } catch {
            errorMessage = "查询失败：\(error.localizedDescription)"
            loading = false
        }
    }

    private func loadForecast(lat: Double, lon: Double) async throws {
        let f = try await WeatherService.forecast(lat: lat, lon: lon)
        forecast = f
        loading = false
        advice = ""
        adviceState = .idle
    }

    func askAI() async {
        guard let f = forecast else { return }
        guard let key = Keychain.read("aiKey"), !key.isEmpty else {
            adviceState = .failed("还没配 API Key，去右上角设置里填一下嘛。")
            return
        }
        aiLoading = true
        adviceState = .loading
        let defaults = UserDefaults.standard
        let config = AIConfig(
            baseURL: defaults.string(forKey: "aiBaseURL") ?? "https://api.deepseek.com/v1",
            apiKey: key,
            model: defaults.string(forKey: "aiModel") ?? "deepseek-chat"
        )
        do {
            advice = try await AIClient.shared.advice(for: f, place: place, config: config)
            adviceState = .ready
        } catch {
            adviceState = .failed("AI 开小差了：\(error.localizedDescription)")
        }
        aiLoading = false
    }
}
