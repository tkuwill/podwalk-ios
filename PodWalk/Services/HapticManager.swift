import AudioToolbox
import UIKit

@MainActor
final class HapticManager {
    static let shared = HapticManager()

    private let selectionGenerator = UISelectionFeedbackGenerator()
    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let rigidImpact = UIImpactFeedbackGenerator(style: .rigid)

    private init() {
        prepareAll()
    }

    func prepareAll() {
        selectionGenerator.prepare()
        lightImpact.prepare()
        mediumImpact.prepare()
        rigidImpact.prepare()
    }

    /// Classic iPod Click Wheel tick: crisp Taptic click + optional subtle acoustic click
    func wheelTick(haptics: Bool, sound: Bool) {
        if haptics {
            selectionGenerator.selectionChanged()
            selectionGenerator.prepare()
        }
        if sound {
            // System keyboard/picker subtle mechanical tick (1104)
            AudioServicesPlaySystemSound(1104)
        }
    }

    /// Center / Menu / Next / Prev button tap on iPod
    func ipodButtonPress(haptics: Bool, sound: Bool) {
        if haptics {
            lightImpact.impactOccurred(intensity: 0.85)
            lightImpact.prepare()
        }
        if sound {
            AudioServicesPlaySystemSound(1105)
        }
    }

    /// Walkman mechanical transport button (PLAY / STOP / REW / FF) with heavier tactile clunk
    func walkmanMechanicalClick(haptics: Bool, sound: Bool) {
        if haptics {
            rigidImpact.impactOccurred(intensity: 1.0)
            rigidImpact.prepare()
        }
        if sound {
            AudioServicesPlaySystemSound(1103)
        }
    }

    /// Mode switch / confirmation feedback
    func modeSwitch(haptics: Bool) {
        guard haptics else { return }
        mediumImpact.impactOccurred()
        mediumImpact.prepare()
    }
}
