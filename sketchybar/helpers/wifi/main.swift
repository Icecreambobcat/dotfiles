import AppKit
import CoreLocation
import CoreWLAN

final class Reader: NSObject, CLLocationManagerDelegate {
    let manager = CLLocationManager()
    let prompt = CommandLine.arguments.contains("--authorize")

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .notDetermined where prompt:
            NSApp.activate(ignoringOtherApps: true)
            manager.requestWhenInUseAuthorization()
        case .authorizedAlways, .authorizedWhenInUse:
            if let name = CWWiFiClient.shared().interface(withName: "en0")?.ssid(),
               !name.isEmpty, name != "<redacted>" {
                print(name)
                exit(0)
            }
            exit(1)
        default:
            exit(2)
        }
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let reader = Reader()
reader.manager.delegate = reader
DispatchQueue.main.asyncAfter(deadline: .now() + (reader.prompt ? 90 : 3)) {
    exit(3)
}
app.run()
