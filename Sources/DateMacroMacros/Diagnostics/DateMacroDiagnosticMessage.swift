import SwiftDiagnostics

struct DateMacroDiagnosticMessage: DiagnosticMessage {
    let message: String

    let diagnosticID: MessageID

    let severity: DiagnosticSeverity

    init(
        message: String,
        id: String,
        severity: DiagnosticSeverity,
    ) {
        self.message = message
        diagnosticID = MessageID(dateMacroId: id)
        self.severity = severity
    }
}
