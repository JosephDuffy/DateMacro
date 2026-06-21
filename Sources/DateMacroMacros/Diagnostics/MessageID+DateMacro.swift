import SwiftDiagnostics

extension MessageID {
    init(dateMacroId: String) {
        self.init(domain: "uk.josephduffy.DateMacro", id: dateMacroId)
    }
}
