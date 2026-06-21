import Foundation
import SwiftSyntax

struct ParsedTimeZone {
  let timeZone: TimeZone
  let isMachineDependent: Bool
}

enum TimeZoneParser {
  static func parse(_ expression: ExprSyntax) throws -> ParsedTimeZone {
    let unwrapped = expression.removingForceUnwraps

    if let memberAccess = unwrapped.as(MemberAccessExprSyntax.self) {
      return try parseMemberAccess(memberAccess)
    }

    if let functionCall = unwrapped.as(FunctionCallExprSyntax.self) {
      return try parseFunctionCall(functionCall)
    }

    throw TimeZoneParserError.unsupported
  }

  private static func parseMemberAccess(
    _ memberAccess: MemberAccessExprSyntax
  ) throws -> ParsedTimeZone {
    switch memberAccess.declName.baseName.text {
    case "gmt":
      return ParsedTimeZone(timeZone: TimeZone(secondsFromGMT: 0)!, isMachineDependent: false)
    case "current":
      return ParsedTimeZone(timeZone: .current, isMachineDependent: true)
    case "autoupdatingCurrent":
      return ParsedTimeZone(timeZone: .autoupdatingCurrent, isMachineDependent: true)
    default:
      throw TimeZoneParserError.unsupported
    }
  }

  private static func parseFunctionCall(
    _ functionCall: FunctionCallExprSyntax
  ) throws -> ParsedTimeZone {
    let calledName: String
    if let calledExpression = functionCall.calledExpression.as(DeclReferenceExprSyntax.self) {
      calledName = calledExpression.baseName.text
    } else if let memberAccess = functionCall.calledExpression.as(MemberAccessExprSyntax.self) {
      calledName = memberAccess.declName.baseName.text
    } else {
      throw TimeZoneParserError.unsupported
    }

    guard calledName == "TimeZone" || calledName == "init" else {
      throw TimeZoneParserError.unsupported
    }

    guard functionCall.arguments.count == 1,
      let argument = functionCall.arguments.first,
      let label = argument.label?.text
    else {
      throw TimeZoneParserError.unsupported
    }

    switch label {
    case "secondsFromGMT":
      guard let seconds = argument.expression.staticIntegerLiteral else {
        throw TimeZoneParserError.unsupported
      }

      guard let timeZone = TimeZone(secondsFromGMT: seconds) else {
        throw TimeZoneParserError.invalidTimeZone
      }

      return ParsedTimeZone(timeZone: timeZone, isMachineDependent: false)
    case "identifier":
      guard let identifier = argument.expression.staticStringLiteral else {
        throw TimeZoneParserError.unsupported
      }

      guard let timeZone = TimeZone(identifier: identifier) else {
        throw TimeZoneParserError.invalidTimeZone
      }

      return ParsedTimeZone(timeZone: timeZone, isMachineDependent: false)
    case "abbreviation":
        guard let abbreviation = argument.expression.staticStringLiteral else {
            throw TimeZoneParserError.unsupported
        }

        guard let timeZone = TimeZone(abbreviation: abbreviation) else {
            throw TimeZoneParserError.invalidTimeZone
        }

        return ParsedTimeZone(timeZone: timeZone, isMachineDependent: false)
    default:
      throw TimeZoneParserError.unsupported
    }
  }
}

private extension ExprSyntax {
  var removingForceUnwraps: ExprSyntax {
    guard let forceUnwrap = self.as(ForceUnwrapExprSyntax.self) else {
      return self
    }

    return ExprSyntax(forceUnwrap.expression).removingForceUnwraps
  }

  var staticIntegerLiteral: Int? {
    if let integerLiteral = self.as(IntegerLiteralExprSyntax.self) {
      return Int(integerLiteral.literal.text.replacingOccurrences(of: "_", with: ""))
    }

    if let prefix = self.as(PrefixOperatorExprSyntax.self),
      prefix.operator.text == "-",
      let integer = ExprSyntax(prefix.expression).staticIntegerLiteral
    {
      return -integer
    }

    return nil
  }

  var staticStringLiteral: String? {
    guard let literal = self.as(StringLiteralExprSyntax.self),
      literal.segments.count == 1,
      let segment = literal.segments.first?.as(StringSegmentSyntax.self)
    else {
      return nil
    }

    return segment.content.text
  }
}

enum TimeZoneParserError: Error {
  case invalidTimeZone
  case unsupported
}
