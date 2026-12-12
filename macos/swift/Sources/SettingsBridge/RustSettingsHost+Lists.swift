// What the Agent access rows read from the core: the programs let in (the core's desk, revoked through the hook server).

import SettingsModel
import WormholeBindings

extension RustSettingsHost {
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
