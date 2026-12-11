import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var engine: SyncEngine

    var body: some View {
        NavigationView {
            Group {
                if engine.isPaired {
                    SyncView()
                } else {
                    PairView()
                }
            }
            .navigationTitle("隔空桥")
            .navigationBarTitleDisplayMode(.inline)
        }
        .navigationViewStyle(.stack)
    }
}

private struct PairView: View {
    @EnvironmentObject private var engine: SyncEngine

    var body: some View {
        Form {
            Section {
                TextField("http://192.168.1.23:8899", text: $engine.serverText)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
            } header: {
                Text("电脑地址")
            } footer: {
                Text("在电脑的隔空桥窗口右上角可以看到这个地址，手机和电脑要连同一个 Wi-Fi。")
            }

            Section("配对码") {
                TextField("6 位数字", text: $engine.codeText)
                    .keyboardType(.numberPad)
            }

            Section("设备名称") {
                TextField("我的 iPhone", text: $engine.nameText)
            }

            Section {
                Button {
                    Task { await engine.pair() }
                } label: {
                    HStack {
                        Spacer()
                        if engine.busy {
                            ProgressView().padding(.trailing, 6)
                        }
                        Text(engine.busy ? "绑定中…" : "绑定")
                            .fontWeight(.semibold)
                        Spacer()
                    }
                }
                .disabled(engine.busy)
            }

            Section {
                Text(engine.status)
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
        }
    }
}

private struct SyncView: View {
    @EnvironmentObject private var engine: SyncEngine
    @State private var showUnbind = false

    var body: some View {
        List {
            Section("状态") {
                Text(engine.status)
                    .font(.subheadline)
                HStack {
                    Text("已保存到相册")
                    Spacer()
                    Text("\(engine.savedCount) 个")
                        .foregroundColor(.secondary)
                }
                if !engine.lastSaved.isEmpty {
                    Text("最近：\(engine.lastSaved)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Section {
                Toggle("收到视频自动存相册", isOn: $engine.autoSave)
                Button {
                    engine.syncNow()
                } label: {
                    HStack {
                        Text("立即同步")
                        Spacer()
                        if engine.busy { ProgressView() }
                    }
                }
                .disabled(engine.busy)
            } footer: {
                Text("保持 App 打开时，电脑投送过来的视频和图片会自动保存到系统相册。")
            }

            Section {
                Toggle("保持屏幕常亮", isOn: $engine.keepAwake)
            } footer: {
                Text("打开后 App 在前台不会被系统锁屏暂停，适合把手机放在桌上持续接收。")
            }

            Section("连接") {
                HStack {
                    Text("电脑")
                    Spacer()
                    Text(engine.serverText)
                        .font(.footnote)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                Button("解除绑定", role: .destructive) {
                    showUnbind = true
                }
            }
        }
        .confirmationDialog("解除绑定后需要重新输入配对码", isPresented: $showUnbind, titleVisibility: .visible) {
            Button("解除绑定", role: .destructive) {
                Task { await engine.unbind() }
            }
            Button("取消", role: .cancel) {}
        }
    }
}
