import DateMacroFoundation
import Foundation

@freestanding(expression)
public macro date(
  _ dateString: StaticString,
  format: DateMacroFormat,
  timeZone: Foundation.TimeZone? = nil
) -> Foundation.Date = #externalMacro(
  module: "DateMacroMacros",
  type: "DateMacro"
)
