import Foundation
import SwiftUI

@MainActor
final class AppSettings: ObservableObject {
    @Published var playerMode: PlayerMode {
        didSet { UserDefaults.standard.set(playerMode.rawValue, forKey: "pw_playerMode") }
    }

    @Published var ipodChassis: IPodChassisStyle {
        didSet { UserDefaults.standard.set(ipodChassis.rawValue, forKey: "pw_ipodChassis") }
    }

    @Published var walkmanStyle: WalkmanStyle {
        didSet { UserDefaults.standard.set(walkmanStyle.rawValue, forKey: "pw_walkmanStyle") }
    }

    @Published var hapticsEnabled: Bool {
        didSet { UserDefaults.standard.set(hapticsEnabled, forKey: "pw_hapticsEnabled") }
    }

    @Published var clickSoundEnabled: Bool {
        didSet { UserDefaults.standard.set(clickSoundEnabled, forKey: "pw_clickSoundEnabled") }
    }

    @Published var wheelSensitivity: Double {
        didSet { UserDefaults.standard.set(wheelSensitivity, forKey: "pw_wheelSensitivity") }
    }

    init() {
        let defaults = UserDefaults.standard
        self.playerMode = PlayerMode(rawValue: defaults.string(forKey: "pw_playerMode") ?? "") ?? .ipod
        self.ipodChassis = IPodChassisStyle(rawValue: defaults.string(forKey: "pw_ipodChassis") ?? "") ?? .silver
        self.walkmanStyle = WalkmanStyle(rawValue: defaults.string(forKey: "pw_walkmanStyle") ?? "") ?? .tpsL2Blue
        self.hapticsEnabled = defaults.object(forKey: "pw_hapticsEnabled") as? Bool ?? true
        self.clickSoundEnabled = defaults.object(forKey: "pw_clickSoundEnabled") as? Bool ?? true
        let savedSens = defaults.double(forKey: "pw_wheelSensitivity")
        self.wheelSensitivity = savedSens > 0 ? savedSens : 1.0
    }

    func toggleMode() {
        playerMode = (playerMode == .ipod) ? .walkman : .ipod
    }

    func cycleIPodChassis() {
        let all = IPodChassisStyle.allCases
        guard let idx = all.firstIndex(of: ipodChassis) else { return }
        ipodChassis = all[(idx + 1) % all.count]
    }

    func cycleWalkmanStyle() {
        let all = WalkmanStyle.allCases
        guard let idx = all.firstIndex(of: walkmanStyle) else { return }
        walkmanStyle = all[(idx + 1) % all.count]
    }
}
