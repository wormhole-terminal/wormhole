// What the Profile and Agent access rows read from the core: the profiles (made and deleted here, core's `ProfileList`)
// and the programs let in (the core's desk, revoked through the hook server).

import SettingsModel
import WormholeBindings

extension RustSettingsHost {
    func refreshProfiles() {
        records.profiles = ((try? settingsProfiles()) ?? []).map(RecordMapping.choice)
        refreshProfile()
    }

    public func makeProfile(name: String, copyOf: String?) -> String? {
        do {
            let id = try settingsCreateProfile(name: name, copyOf: copyOf)
            refreshProfiles()
            // Deferred: the sheet that asked is still on its way out, and the switch rebuilds this window.
            let enter = platform.profileCreated
            Task { @MainActor in enter(id) }
            return nil
        } catch {
            return SettingsFailure.sentence(error)
        }
    }

    public func removeProfile(_ id: String) -> String? {
        do {
            platform.willDeleteProfile(id)
            try settingsDeleteProfile(id: id)
            refreshProfiles()
            return nil
        } catch {
            return SettingsFailure.sentence(error)
        }
    }

    func refreshApprovals() { records.approvals = platform.approvals().map(RecordMapping.approval) }

    public func revoke(_ approval: ApprovalRecord) {
        platform.revokeApproval(approval.number, approval.isStored)
        refreshApprovals()
    }

    public func setCapability(_ capability: ApprovalCapability, on: Bool, of approval: ApprovalRecord) {
        platform.setApprovalCapability(approval.number, approval.isStored, RecordMapping.record(capability), on)
        refreshApprovals()
    }
}
