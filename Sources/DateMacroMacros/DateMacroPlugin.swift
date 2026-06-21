import SwiftCompilerPlugin
import SwiftSyntaxMacros

@main
struct DateMacroPlugin: CompilerPlugin {
  let providingMacros: [Macro.Type] = [
    DateMacro.self,
  ]
}
