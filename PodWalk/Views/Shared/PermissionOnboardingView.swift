import SwiftUI
import UIKit

struct PermissionOnboardingView: View {
    @ObservedObject var musicManager: AppleMusicManager
    @ObservedObject var settings: AppSettings
    @Environment(\.dismiss) private var dismiss

    private var lang: AppLanguage { settings.language }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [Color(hex: 0x2B59C3), Color(hex: 0x1D3557)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 78, height: 78)
                        Image(systemName: "music.note.house.fill")
                            .font(.system(size: 34))
                            .foregroundColor(.white)
                    }
                    .padding(.top, 10)

                    VStack(spacing: 8) {
                        Text(L10n.t(.permHeading, lang))
                            .font(.title2.bold())
                            .multilineTextAlignment(.center)
                        Text(L10n.t(.permBody, lang))
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 16)
                    }

                    // In-App Language Picker Card (8 languages)
                    languageCard

                    statusCard

                    VStack(spacing: 12) {
                        if musicManager.authState == .notDetermined {
                            Button {
                                musicManager.requestAuthorization()
                            } label: {
                                Label(L10n.t(.permAllowButton, lang), systemImage: "checkmark.shield.fill")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                            }
                            .buttonStyle(.borderedProminent)
                        } else if musicManager.authState == .denied || musicManager.authState == .restricted {
                            Button {
                                if let url = URL(string: UIApplication.openSettingsURLString) {
                                    UIApplication.shared.open(url)
                                }
                            } label: {
                                Label(L10n.t(.permOpenSettingsButton, lang), systemImage: "gear")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                            }
                            .buttonStyle(.borderedProminent)
                        } else {
                            Button {
                                musicManager.loadLibraryAsync()
                                dismiss()
                            } label: {
                                Label(L10n.t(.permResyncButton, lang), systemImage: "arrow.clockwise")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                            }
                            .buttonStyle(.borderedProminent)
                        }

                        Button {
                            musicManager.enableDemoModeFallback(silent: false)
                            dismiss()
                        } label: {
                            Text(L10n.t(.permDemoButton, lang))
                                .font(.subheadline.weight(.medium))
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        }
                        .buttonStyle(.bordered)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                }
            }
            .navigationTitle(L10n.t(.permNavTitle, lang))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(L10n.t(.done, lang)) { dismiss() }
                }
            }
            .onChange(of: musicManager.authState) { newValue in
                if newValue == .authorized && !musicManager.isDemoMode && !musicManager.songs.isEmpty {
                    dismiss()
                }
            }
        }
    }

    private var languageCard: some View {
        HStack {
            Label(L10n.t(.permLanguageLabel, lang), systemImage: "globe")
                .font(.subheadline.weight(.semibold))
            Spacer()
            Picker("", selection: $settings.language) {
                ForEach(AppLanguage.allCases) { option in
                    Text(option.nativeName).tag(option)
                }
            }
            .pickerStyle(.menu)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .padding(.horizontal, 20)
    }

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Circle()
                    .fill(statusColor)
                    .frame(width: 10, height: 10)
                Text(statusTitle)
                    .font(.subheadline.bold())
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                if musicManager.isLoadingLibrary {
                    ProgressView()
                }
            }
            if !musicManager.libraryStatusMessage.isEmpty {
                Text(musicManager.libraryStatusMessage)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(L10n.t(.permTip, lang))
                .font(.caption2)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 2)
        }
        .padding(14)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .padding(.horizontal, 20)
    }

    private var statusTitle: String {
        switch musicManager.authState {
        case .authorized:
            return musicManager.isDemoMode
                ? L10n.t(.permStatusAuthorizedDemo, lang)
                : L10n.authorizedCount(musicManager.songs.count, lang)
        case .notDetermined:
            return L10n.t(.permStatusNotDetermined, lang)
        case .denied:
            return L10n.t(.permStatusDenied, lang)
        case .restricted:
            return L10n.t(.permStatusRestricted, lang)
        }
    }

    private var statusColor: Color {
        switch musicManager.authState {
        case .authorized: return musicManager.isDemoMode ? .orange : .green
        case .notDetermined: return .orange
        case .denied, .restricted: return .red
        }
    }
}
