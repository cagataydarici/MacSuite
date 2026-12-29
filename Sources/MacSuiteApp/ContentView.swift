import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        NavigationSplitView {
            SidebarView()
        } detail: {
            Group {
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
                default:
                    DashboardView(section: model.activeSection)
                }
            }
        }
        .task {
            model.start()
        }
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
        .alert("Karantinayı boşaltma onayı", isPresented: $model.showQuarantinePurgeAllConfirmation) {
            Button("Vazgeç", role: .cancel) {}
            Button("Tümünü Kalıcı Sil", role: .destructive) {
                model.performQuarantinePurgeAll()
            }
        } message: {
            Text(model.quarantinePurgeAllMessage)
        }
    }
}
