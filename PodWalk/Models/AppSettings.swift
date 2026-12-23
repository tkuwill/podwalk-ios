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

    @Published var e463Color: WalkmanE463Color {
        didSet { UserDefaults.standard.set(e463Color.rawValue, forKey: "pw_e463Color") }
    }

    @Published var e463EQ: WalkmanEQPreset {
        didSet { UserDefaults.standard.set(e463EQ.rawValue, forKey: "pw_e463EQ") }
    }

    @Published var e463CoverBrowseUnit: WalkmanCoverBrowseUnit {
        didSet { UserDefaults.standard.set(e463CoverBrowseUnit.rawValue, forKey: "pw_e463CoverBrowseUnit") }
    }

    @Published var e463CoverStyle: WalkmanCoverScrollStyle {
        didSet { UserDefaults.standard.set(e463CoverStyle.rawValue, forKey: "pw_e463CoverStyle") }
    }

    @Published var e463CoverShowText: Bool {
        didSet { UserDefaults.standard.set(e463CoverShowText, forKey: "pw_e463CoverShowText") }
    }

    @Published var e463Screensaver: WalkmanScreensaverStyle {
        didSet { UserDefaults.standard.set(e463Screensaver.rawValue, forKey: "pw_e463Screensaver") }
    }

    @Published var cassetteShell: CassetteShellStyle {
        didSet { UserDefaults.standard.set(cassetteShell.rawValue, forKey: "pw_cassetteShell") }
    }

    @Published var cassetteLabelFont: CassetteLabelFont {
        didSet { UserDefaults.standard.set(cassetteLabelFont.rawValue, forKey: "pw_cassetteLabelFont") }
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

    @Published var language: AppLanguage {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: "pw_language") }
    }

    init() {
        let defaults = UserDefaults.standard
        self.playerMode = PlayerMode(rawValue: defaults.string(forKey: "pw_playerMode") ?? "") ?? .ipod
        self.ipodChassis = IPodChassisStyle(rawValue: defaults.string(forKey: "pw_ipodChassis") ?? "") ?? .silver
        self.walkmanStyle = WalkmanStyle(rawValue: defaults.string(forKey: "pw_walkmanStyle") ?? "") ?? .tpsL2Blue
        self.e463Color = WalkmanE463Color(rawValue: defaults.string(forKey: "pw_e463Color") ?? "") ?? .deepBlue
        self.e463EQ = WalkmanEQPreset(rawValue: defaults.string(forKey: "pw_e463EQ") ?? "") ?? .clearBass
        self.e463CoverBrowseUnit = WalkmanCoverBrowseUnit(rawValue: defaults.string(forKey: "pw_e463CoverBrowseUnit") ?? "") ?? .albums
        self.e463CoverStyle = WalkmanCoverScrollStyle(rawValue: defaults.string(forKey: "pw_e463CoverStyle") ?? "") ?? .walkmanConveyor
        self.e463CoverShowText = defaults.object(forKey: "pw_e463CoverShowText") as? Bool ?? true
        self.e463Screensaver = WalkmanScreensaverStyle(rawValue: defaults.string(forKey: "pw_e463Screensaver") ?? "") ?? .digitalClock
        self.cassetteShell = CassetteShellStyle(rawValue: defaults.string(forKey: "pw_cassetteShell") ?? "") ?? .typeII
        self.cassetteLabelFont = CassetteLabelFont(rawValue: defaults.string(forKey: "pw_cassetteLabelFont") ?? "") ?? .handwritten
        self.hapticsEnabled = defaults.object(forKey: "pw_hapticsEnabled") as? Bool ?? true
        self.clickSoundEnabled = defaults.object(forKey: "pw_clickSoundEnabled") as? Bool ?? true
        let savedSens = defaults.double(forKey: "pw_wheelSensitivity")
        self.wheelSensitivity = savedSens > 0 ? savedSens : 1.0
        if let savedLang = defaults.string(forKey: "pw_language"),
           let parsedLang = AppLanguage(rawValue: savedLang) {
            self.language = parsedLang
        } else {
            self.language = AppLanguage.systemDefault
        }
    }

    func toggleMode() {
        let all = PlayerMode.allCases
        guard let idx = all.firstIndex(of: playerMode) else { return }
        playerMode = all[(idx + 1) % all.count]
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

    func cycleE463Color() {
        let all = WalkmanE463Color.allCases
        guard let idx = all.firstIndex(of: e463Color) else { return }
        e463Color = all[(idx + 1) % all.count]
    }

    func cycleE463EQ() {
        let all = WalkmanEQPreset.allCases
        guard let idx = all.firstIndex(of: e463EQ) else { return }
        e463EQ = all[(idx + 1) % all.count]
    }

    func cycleCassetteShell() {
        let all = CassetteShellStyle.allCases
        guard let idx = all.firstIndex(of: cassetteShell) else { return }
        cassetteShell = all[(idx + 1) % all.count]
    }

    func toggleCassetteLabelFont() {
        cassetteLabelFont = (cassetteLabelFont == .handwritten) ? .clean : .handwritten
    }
}
