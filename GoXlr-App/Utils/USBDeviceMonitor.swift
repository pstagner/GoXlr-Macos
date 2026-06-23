import Foundation
import IOKit
import IOKit.usb
import GoXlrKit

/// Polls for TC-Helicon GoXLR USB presence and triggers cleanup when the device
/// disappears without a graceful daemon patch (common with Thunderbolt docks).
final class USBDeviceMonitor {
    static let shared = USBDeviceMonitor()

    private let goxlrVendorID: UInt16 = 0x1220
    private var timer: Timer?
    private var lastConnected = false

    private init() {}

    func start() {
        lastConnected = isGoXLRConnected()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in
            self?.poll()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func poll() {
        let connected = isGoXLRConnected()

        if lastConnected && !connected {
            GoXlr.shared.handleAllDevicesDisconnected()
        }

        lastConnected = connected
    }

    private func isGoXLRConnected() -> Bool {
        var iterator: io_iterator_t = 0
        let matching = IOServiceMatching(kIOUSBDeviceClassName) as NSMutableDictionary?

        guard let matching,
              IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iterator) == KERN_SUCCESS else {
            return false
        }

        defer { IOObjectRelease(iterator) }

        var service = IOIteratorNext(iterator)
        while service != 0 {
            defer {
                IOObjectRelease(service)
                service = IOIteratorNext(iterator)
            }

            if usbVendorID(for: service) == goxlrVendorID {
                return true
            }
        }

        return false
    }

    private func usbVendorID(for service: io_service_t) -> UInt16? {
        var vendorID: UInt16 = 0
        let size = MemoryLayout<UInt16>.size
        let status = IORegistryEntryCreateCFProperty(
            service,
            kUSBVendorID as CFString,
            kCFAllocatorDefault,
            0
        )

        guard status != nil,
              CFGetTypeID(status!) == CFNumberGetTypeID() else {
            return nil
        }

        let number = status! as! CFNumber
        guard CFNumberGetValue(number, .sInt16Type, &vendorID) else {
            return nil
        }

        return vendorID
    }
}