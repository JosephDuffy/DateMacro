import Foundation
import SwiftDiagnostics
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

public struct DateMacro: ExpressionMacro {
  public static func expansion(
    of node: some FreestandingMacroExpansionSyntax,
    in context: some MacroExpansionContext
  ) throws -> ExprSyntax {
    let arguments = Array(node.arguments)

    guard arguments.count >= 2 else {
      throw DateMacroDiagnostic.expectedFormatLabel.error(at: node)
    }

    guard arguments.count <= 3 else {
      throw DateMacroDiagnostic.unexpectedArgument.error(at: arguments[3])
    }

    guard let dateString = arguments[0].expression.staticStringLiteral else {
      throw DateMacroDiagnostic.expectedStringLiteral.error(at: arguments[0])
    }

    guard arguments[1].label?.text == "format" else {
      throw DateMacroDiagnostic.expectedFormatLabel.error(at: arguments[1])
    }

    guard arguments[1].expression.isISO8601Format else {
      throw DateMacroDiagnostic.expectedISO8601Format.error(at: arguments[1])
    }

    var timeZone: ParsedTimeZone?
    if arguments.count == 3 {
      guard arguments[2].label?.text == "timeZone" else {
        throw DateMacroDiagnostic.unexpectedArgument.error(at: arguments[2])
      }

      do {
        timeZone = try TimeZoneParser.parse(arguments[2].expression)
      } catch TimeZoneParserError.invalidTimeZone {
        throw DateMacroDiagnostic.invalidTimeZone.error(at: arguments[2])
      } catch {
        throw DateMacroDiagnostic.unsupportedTimeZone.error(at: arguments[2])
      }

      if timeZone?.isMachineDependent == true {
          var fixedArgument = arguments[2]
          fixedArgument.expression = ExprSyntax(
            FunctionCallExprSyntax(
                calledExpression: DeclReferenceExprSyntax(baseName: "TimeZone"),
                leftParen: .leftParenToken(),
                arguments: [
                    LabeledExprSyntax(
                        label: "identifier",
                        expression: StringLiteralExprSyntax(content: TimeZone.current.identifier),
                    )
                ],
                rightParen: .rightParenToken(),
              )
            )
        context.diagnose(
            .init(
                node: Syntax(arguments[2]),
                message: DateMacroDiagnostic.machineDependentTimeZone,
                fixIts: [
                    .init(
                        message: DateMacroFixItMessage(
                            id: "replace-machine-dependent-time-zone",
                            message: "Replace '\(arguments[2].expression)' with '\(fixedArgument.expression)'",
                        ),
                        changes: [
                            .replace(oldNode: Syntax(arguments[2]), newNode: Syntax(fixedArgument)),
                        ]
                    ),
                ],
            )
        )
      }
    }

    do {
      let parsedDate = try ISO8601LiteralParser.parse(dateString, timeZone: timeZone?.timeZone)

      if parsedDate.usedStringTimeZone, timeZone != nil {
          var fixedArguments = node.arguments
          fixedArguments.removeArgument(at: 2)
          var removedArgument = arguments[2]
          removedArgument.leadingTrivia = []
          removedArgument.trailingTrivia = []
        context.diagnose(.init(
          node: Syntax(arguments[2]),
          message: DateMacroDiagnostic.timeZoneIgnored,
          fixIts: [
            .init(
                message: DateMacroFixItMessage(id: "remove-time-zone-parameter", message: "Remove '\(removedArgument)'"),
              changes: [
                .replace(oldNode: Syntax(node.arguments), newNode: Syntax(fixedArguments)),
              ]
            ),
          ]
        ))
      }

      if parsedDate.defaultedDateOnlyToUTC {
        let fixedExpression = node.addingGMTTimeZoneArgument()
        context.diagnose(.init(
          node: Syntax(arguments[0]),
          message: DateMacroDiagnostic.dateOnlyDefaultsToUTC,
          fixIts: [
            .init(
              message: DateMacroFixIt.addGMTTimeZone,
              changes: [
                .replace(oldNode: Syntax(node), newNode: Syntax(fixedExpression)),
              ]
            ),
          ]
        ))
      }

      let timestamp = parsedDate.date.timeIntervalSince1970
      return "Foundation.Date(timeIntervalSince1970: \(raw: String(timestamp)))"
    } catch {
        throw DiagnosticsError(diagnostics: [
            Diagnostic(
                node: node,
                message: DateMacroDiagnosticMessage(
                    message: "Invalid date string: \(error)",
                    id: "invalid-date-string",
                    severity: .error,
                ),
            ),
        ])
    }
  }
}

private extension DateMacroDiagnostic {
  func error(at node: some SyntaxProtocol) -> DiagnosticsError {
    DiagnosticsError(diagnostics: [
      Diagnostic(node: node, message: self),
    ])
  }
}

private extension FreestandingMacroExpansionSyntax {
  func addingGMTTimeZoneArgument() -> ExprSyntax {
    var source = description.trimmingCharacters(in: .whitespacesAndNewlines)
    if let closeParenthesisIndex = source.lastIndex(of: ")") {
      source.insert(contentsOf: ", timeZone: .gmt", at: closeParenthesisIndex)
    }

    return "\(raw: source)"
  }

  func removingTimeZoneArgument(
    dateArgument: LabeledExprSyntax,
    formatArgument: LabeledExprSyntax
  ) -> ExprSyntax {
    let formatLabel = formatArgument.label?.text ?? "format"
    let source = "#\(macroName)(\(dateArgument.expression.trimmedDescription), \(formatLabel): \(formatArgument.expression.trimmedDescription))"
    return "\(raw: source)"
  }
}

private extension SyntaxProtocol {
  var trimmedDescription: String {
    description.trimmingCharacters(in: .whitespacesAndNewlines)
  }
}

private extension ExprSyntax {
  var staticStringLiteral: String? {
    guard let literal = self.as(StringLiteralExprSyntax.self),
      literal.segments.count == 1,
      let segment = literal.segments.first?.as(StringSegmentSyntax.self)
    else {
      return nil
    }

    return segment.content.text
  }

  var isISO8601Format: Bool {
    if let memberAccess = self.as(MemberAccessExprSyntax.self) {
      return memberAccess.declName.baseName.text == "iso8601"
    }

    return description
      .trimmingCharacters(in: .whitespacesAndNewlines)
      .hasSuffix(".iso8601")
  }
}

extension LabeledExprListSyntax {
    mutating func removeArgument(at index: Int) {
        var arguments = Array(self)
        guard index < arguments.count, index >= 0 else { return }
        if index != 0, index == arguments.indices.last, arguments[index].trailingComma == nil {
            // There's another argument before this one, it's the last argument, and the argument
            // do not have a trailing comma. We remove the comma from the previous argument to
            // match this style. If there is a trailing comma on this argument assume it's
            // multi-line and the user is following SE-0439.
            arguments[index - 1].trailingComma = nil
        }
        arguments.remove(at: index)
        self = LabeledExprListSyntax(arguments)
    }
}
