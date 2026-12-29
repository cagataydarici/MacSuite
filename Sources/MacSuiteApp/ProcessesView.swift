import SwiftUI
import MacSuiteCore

struct ProcessesView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                controls
                listCard
            }
            .padding(24)
        }
        .background(
            LinearGradient(
                colors: [Color.accentColor.opacity(0.10), Color(nsColor: .windowBackgroundColor)],
                startPoint: .topLeading,
                endPoint: .center
            )
        )
        .alert("İşlem sonlandırılsın mı?", isPresented: $model.showKillConfirmation, presenting: model.processToKill) { process in
            Button("Vazgeç", role: .cancel) {
                model.processToKill = nil
            }
            Button(model.killForce ? "Zorla Sonlandır" : "Sonlandır", role: .destructive) {
                model.confirmKill()
            }
        } message: { process in
            Text(model.killForce
                 ? "\(process.name) (PID \(process.pid)) SIGKILL ile zorla sonlandırılacak. Kaydedilmemiş veriler kaybolabilir."
                 : "\(process.name) (PID \(process.pid)) SIGTERM ile normal şekilde sonlandırılacak.")
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text("İşlemler")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                Text("\(model.processes.count) çalışan işlem · 1 saniyede bir güncellenir")
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
    }

    private var controls: some View {
        HStack(spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("İşlem, PID veya kullanıcı ara…", text: $model.processSearchText)
                    .textFieldStyle(.plain)
                if !model.processSearchText.isEmpty {
                    Button {
                        model.processSearchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 9, style: .continuous))

            Picker("Sırala", selection: $model.processSort) {
                ForEach(ProcessSortOrder.allCases) { order in
                    Text(order.title).tag(order)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 210)
        }
    }

    private var listCard: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Text("İşlem").frame(maxWidth: .infinity, alignment: .leading)
                Text("Kullanıcı").frame(width: 70, alignment: .leading)
                Text("İş Parçacığı").frame(width: 54, alignment: .trailing)
                Text("CPU").frame(width: 64, alignment: .trailing)
                Text("Bellek").frame(width: 76, alignment: .trailing)
                Text("İşlem").frame(width: 128, alignment: .trailing)
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            Divider()

            if model.filteredProcesses.isEmpty {
                Text(model.processes.isEmpty ? "İşlemler yükleniyor…" : "Aramanla eşleşen işlem yok.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
            } else {
                LazyVStack(spacing: 0) {
                    ForEach(model.filteredProcesses) { process in
                        ProcessRow(process: process)
                        Divider().padding(.leading, 16)
                    }
                }
            }
        }
        .glassCard()
    }
}

struct ProcessRow: View {
    @EnvironmentObject private var model: AppModel
    let process: RunningProcess
    @State private var isHovering = false

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(process.name)
                        .font(.system(size: 12.5, weight: .semibold))
                        .lineLimit(1)
                    if process.isProtected {
                        Image(systemName: "lock.shield.fill")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .help(process.protectionReason ?? "Korumalı işlem")
                    }
                }
                Text("PID \(process.pid) · \(process.state)\(process.path.isEmpty ? "" : " · " + process.path)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text(process.user)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .frame(width: 70, alignment: .leading)

            Text("\(process.threads)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 54, alignment: .trailing)

            Text(String(format: "%.1f%%", process.cpuPercent))
                .font(.system(size: 12, weight: .semibold).monospacedDigit())
                .foregroundStyle(process.cpuPercent >= 50 ? .orange : .primary)
                .frame(width: 64, alignment: .trailing)

            Text(ByteFormatter.string(process.memoryBytes))
                .font(.system(size: 12, weight: .medium).monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 76, alignment: .trailing)

            Group {
                if process.isProtected {
                    Image(systemName: "shield.fill")
                        .foregroundStyle(.secondary)
                        .help(process.protectionReason ?? "Korumalı işlem")
                } else {
                    HStack(spacing: 4) {
                        Button("Sonlandır") {
                            model.requestKill(process, force: false)
                        }
                        .controlSize(.small)
                        .help("SIGTERM ile normal sonlandır")

                        Button {
                            model.requestKill(process, force: true)
                        } label: {
                            Image(systemName: "bolt.fill")
                        }
                        .controlSize(.small)
                        .help("SIGKILL ile zorla sonlandır")
                    }
                }
            }
            .frame(width: 128, alignment: .trailing)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(isHovering ? Color.primary.opacity(0.035) : Color.clear)
        .onHover { isHovering = $0 }
    }
}
