import SwiftDiagnostics

enum DateMacroDiagnostic: String, DiagnosticMessage {
  case expectedStringLiteral
  case expectedFormatLabel
  case expectedISO8601Format
  case unexpectedArgument
  case invalidDate
  case invalidTimeZone
  case unsupportedTimeZone
  case dateOnlyDefaultsToUTC
  case timeZoneIgnored
  case machineDependentTimeZone

  var severity: DiagnosticSeverity {
    switch self {
    case .dateOnlyDefaultsToUTC, .timeZoneIgnored, .machineDependentTimeZone:
      .warning
    case .expectedStringLiteral,
      .expectedFormatLabel,
      .expectedISO8601Format,
      .unexpectedArgument,
      .invalidDate,
      .invalidTimeZone,
      .unsupportedTimeZone:
      .error
    }
  }

  var diagnosticID: MessageID {
    MessageID(domain: "DateMacro", id: rawValue)
  }

  var message: String {
    switch self {
    case .expectedStringLiteral:
      "'#date' requires a static string"
    case .expectedFormatLabel:
      "'#date' requires the second argument to have the 'format' label"
    case .expectedISO8601Format:
      "invalid 'format' value"
    case .unexpectedArgument:
      "'#date' only accepts 'dateString', 'format', and 'timeZone' arguments"
    case .invalidDate:
      "invalid ISO-8601 date literal"
    case .invalidTimeZone:
      "invalid 'timezone' value"
    case .unsupportedTimeZone:
      "'#date' can only evaluate statically recognizable `TimeZone` expressions"
    case .dateOnlyDefaultsToUTC:
      "date-only literals default to midnight UTC. Consider adding a time zone to the string or provide the 'timeZone' parameter"
    case .timeZoneIgnored:
      "'timeZone' is ignored because the date string contains a time zone"
    case .machineDependentTimeZone:
      "this time zone is machine-dependent and may produce different timestamps across environments"
    }
  }
}

enum DateMacroFixIt: String, FixItMessage {
  case addGMTTimeZone
  case removeTimeZoneArgument

  var fixItID: MessageID {
    MessageID(domain: "DateMacro", id: rawValue)
  }

  var message: String {
    switch self {
    case .addGMTTimeZone:
      "add `timeZone: .gmt`"
    case .removeTimeZoneArgument:
      "remove `timeZone:`"
    }
  }
}
