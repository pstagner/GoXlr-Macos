import Foundation
import GoXlrKit
import GoXlrKit_Audio

enum DeviceDisconnectHandler {
    static func register() {
        let center = NotificationCenter.default

        center.addObserver(
            forName: .goXlrDeviceDisconnected,
            object: nil,
            queue: .main
        ) { notification in
            guard let serial = notification.userInfo?[GoXlrNotificationKey.serial] as? String else {
                return
            }

            GoXlrAudio.shared.setUp.removeAggregates(forSerial: serial)
        }

        center.addObserver(
            forName: .goXlrAllDevicesDisconnected,
            object: nil,
            queue: .main
        ) { _ in
            for aggregate in GoXlrAudio.shared.managedAggregates {
                aggregate.delete()
            }
            GoXlrAudio.shared.managedAggregates.removeAll()
        }
    }
}