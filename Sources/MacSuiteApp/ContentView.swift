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
        .alert(L("Temizlik onayı", "Cleanup confirmation"), isPresented: $model.showCleanConfirmation) {
            Button(L("Vazgeç", "Cancel"), role: .cancel) {}
            Button(
                model.selectedContainsTrash ? L("Temizle ve Kalıcı Sil", "Clean and Delete Permanently") : L("Temizle", "Clean"),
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
        .alert(L("Bilgi", "Information"), isPresented: $model.showOperationMessage) {
            Button(L("Tamam", "OK"), role: .cancel) {}
        } message: {
            Text(model.operationMessage ?? "")
        }
        .alert(L("Karantinadan kalıcı silme onayı", "Confirm permanent deletion from Quarantine"), isPresented: $model.showQuarantinePurgeConfirmation) {
            Button(L("Vazgeç", "Cancel"), role: .cancel) {
                model.quarantineEntryToPurge = nil
            }
            Button(L("Kalıcı Sil", "Delete Permanently"), role: .destructive) {
                model.performQuarantinePurge()
            }
        } message: {
            Text(model.quarantinePurgeMessage)
        }
        .alert(L("Gizlilik önbelleği taşınsın mı?", "Move privacy cache?"), isPresented: $model.showPrivacyConfirmation) {
            Button(L("Vazgeç", "Cancel"), role: .cancel) {
                model.privacyEntryToQuarantine = nil
            }
            Button(L("Karantinaya Taşı", "Move to Quarantine")) {
                model.performPrivacyQuarantine()
            }
        } message: {
            Text(model.privacyConfirmationMessage)
        }
        .alert(L("Karantinayı boşaltma onayı", "Confirm emptying Quarantine"), isPresented: $model.showQuarantinePurgeAllConfirmation) {
            Button(L("Vazgeç", "Cancel"), role: .cancel) {}
            Button(L("Tümünü Kalıcı Sil", "Delete All Permanently"), role: .destructive) {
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
