import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        NavigationSplitView {
            SidebarView()
        } detail: {
            ZStack {
                detailView
                    .id(model.activeSection)
                    .transition(.opacity.combined(with: .scale(scale: 0.985, anchor: .top)))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(.easeInOut(duration: 0.28), value: model.activeSection)
            .id("\(settings.language.rawValue)-\(settings.themeProfile.rawValue)-\(settings.customAccent.rawValue)")
        }
        .task {
            model.start()
            settings.applyActivationPolicy()
        }
        .onAppear { model.resumeMonitoring() }
        .onDisappear { model.pauseMonitoring() }
        .alert("Temizlik onayı", isPresented: $model.showCleanConfirmation) {
            Button("Vazgeç", role: .cancel) {}
            Button(
                model.selectedContainsTrash ? "Temizle ve Kalıcı Sil" : "Temizle",
                role: model.selectedContainsTrash ? .destructive : nil
            ) {
                model.performClean()
            }
        } message: {
            Text(model.cleanConfirmationMessage)
        }
        .sheet(isPresented: $model.showCleanSummary) {
            CleanSummaryView()
                .environmentObject(model)
                .environmentObject(settings)
        }
        .alert("Bilgi", isPresented: $model.showOperationMessage) {
            Button("Tamam", role: .cancel) {}
        } message: {
            Text(model.operationMessage ?? "")
        }
        .alert("Karantinadan kalıcı silme onayı", isPresented: $model.showQuarantinePurgeConfirmation) {
            Button("Vazgeç", role: .cancel) {
                model.quarantineEntryToPurge = nil
            }
            Button("Kalıcı Sil", role: .destructive) {
                model.performQuarantinePurge()
            }
        } message: {
            Text(model.quarantinePurgeMessage)
        }
        .alert("Gizlilik önbelleği taşınsın mı?", isPresented: $model.showPrivacyConfirmation) {
            Button("Vazgeç", role: .cancel) {
                model.privacyEntryToQuarantine = nil
            }
            Button("Karantinaya Taşı") {
                model.performPrivacyQuarantine()
            }
        } message: {
            Text(model.privacyConfirmationMessage)
        }
        .alert("Karantinayı boşaltma onayı", isPresented: $model.showQuarantinePurgeAllConfirmation) {
            Button("Vazgeç", role: .cancel) {}
            Button("Tümünü Kalıcı Sil", role: .destructive) {
                model.performQuarantinePurgeAll()
            }
        } message: {
            Text(model.quarantinePurgeAllMessage)
        }
    }

    @ViewBuilder
    private var detailView: some View {
        switch model.activeSection {
        case .overview:
            OverviewView()
        case .processes:
            ProcessesView()
        case .startup:
            StartupView()
        case .storage:
            StorageView()
        case .hardware:
            HardwareView()
        case .security:
            SecurityView()
        case .uninstaller:
            UninstallerView()
        case .duplicates:
            DuplicatesView()
        case .history:
            HistoryView()
        case .reports:
            ReportsView()
        case .quarantine:
            QuarantineView()
        case .privacy:
            PrivacyView()
        case .settings:
            SettingsView()
        default:
            DashboardView(section: model.activeSection)
        }
    }
}
