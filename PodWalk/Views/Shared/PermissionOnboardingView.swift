import SwiftUI
import UIKit

struct PermissionOnboardingView: View {
    @ObservedObject var musicManager: AppleMusicManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 22) {
                Spacer(minLength: 12)

                ZStack {
                    Circle()
                        .fill(LinearGradient(colors: [Color(hex: 0x2B59C3), Color(hex: 0x1D3557)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 92, height: 92)
                    Image(systemName: "music.note.house.fill")
                        .font(.system(size: 40))
                        .foregroundColor(.white)
                }

                VStack(spacing: 8) {
                    Text("連接 Apple Music 資料庫")
                        .font(.title2.bold())
                    Text("PodWalk 使用 iOS 原生媒體庫引擎，直接讀取您加入 Apple Music 資料庫的歌曲、專輯與歌單，並支援背景播放與無損音質。")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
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
                            Label("前往 iOS 設定開啟「媒體與 Apple Music」權限", systemImage: "gear")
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
                            Label("重新同步資料庫", systemImage: "arrow.clockwise")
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
                        Text("先使用內建展示模式（Demo Mode）體驗介面")
                            .font(.subheadline.weight(.medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.horizontal, 20)

                Spacer()
            }
            .navigationTitle("資料庫設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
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
                Spacer()
                if musicManager.isLoadingLibrary {
                    ProgressView()
                }
            }
            if !musicManager.libraryStatusMessage.isEmpty {
                Text(musicManager.libraryStatusMessage)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Text("提示：免費 Apple ID 側載版可完整讀取並播放您 Apple Music「資料庫」內的音樂。若想聽新歌，請先在系統內建「音樂」App 點擊「+ 加入資料庫」，再回來重新同步即可。")
                .font(.caption2)
                .foregroundColor(.secondary)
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
