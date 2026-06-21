import SwiftDiagnostics

struct DateMacroFixItMessage: FixItMessage {
    let fixItID: MessageID

    let message: String

    init(id: String, message: String) {
        fixItID = MessageID(dateMacroId: id)
        self.message = message
    }
}
