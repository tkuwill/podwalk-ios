import SwiftUI
import UIKit

struct PermissionOnboardingView: View {
    @ObservedObject var musicManager: AppleMusicManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [Color(hex: 0x2B59C3), Color(hex: 0x1D3557)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 84, height: 84)
                        Image(systemName: "music.note.house.fill")
                            .font(.system(size: 36))
                            .foregroundColor(.white)
                    }
                    .padding(.top, 12)

                    VStack(spacing: 8) {
                        Text("連接 Apple Music 資料庫")
                            .font(.title2.bold())
                            .multilineTextAlignment(.center)
                        Text("PodWalk 使用 iOS 原生媒體庫引擎，直接讀取您加入 Apple Music 資料庫的歌曲、專輯與歌單，並支援背景播放與無損音質。")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 16)
                    }

                    statusCard

                    VStack(spacing: 12) {
                        if musicManager.authState == .notDetermined {
                            Button {
                                musicManager.requestAuthorization()
                            } label: {
                                Label("允許存取 Apple Music 資料庫", systemImage: "checkmark.shield.fill")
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
                                Label("前往 iOS 設定開啟「媒體與 Apple Music」", systemImage: "gear")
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
                                Label("重新同步 Apple Music 資料庫", systemImage: "arrow.clockwise")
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
                            Text("使用內建 Lo-Fi 展示模式（Demo Mode）試聽")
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
            .navigationTitle("資料庫設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
            .onChange(of: musicManager.authState) { newValue in
                if newValue == .authorized && !musicManager.isDemoMode && !musicManager.songs.isEmpty {
                    dismiss()
                }
            }
        }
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
            Text("提示：免費 Apple ID 側載版可完整讀取並播放您 Apple Music「資料庫」內的音樂。若歌曲清單為空，請確認 iPhone 設定 → App → 音樂 中的「同步資料庫」已開啟。")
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
            return musicManager.isDemoMode ? "已授權（目前為展示模式）" : "已連接 Apple Music（\(musicManager.songs.count) 首歌）"
        case .notDetermined:
            return "尚未授權存取媒體資料庫"
        case .denied:
            return "媒體資料庫權限已關閉"
        case .restricted:
            return "此裝置限制存取媒體資料庫"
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
