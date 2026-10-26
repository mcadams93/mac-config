import CoreWLAN
import Foundation

let client = CWWiFiClient.shared()
guard let iface = client.interface(), let ssid = iface.ssid() else {
    print("disconnected")
    exit(0)
}
print("rssi:\(iface.rssiValue())")
