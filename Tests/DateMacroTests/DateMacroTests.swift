import DateMacro
import DateMacroMacros
import Foundation
import MacroTesting
import Testing

@Suite(.macros([DateMacro.self]))
struct DateMacroTests {
  @Test
  func publicMacroExpandsInClientCode() {
    let date = #date("2026-13-15T00:00:00Z", format: .iso8601)
      #date(
        "2026-06-15",
        format: .iso8601,
        timeZone: .current
      )

    #expect(date == Date(timeIntervalSince1970: 1_781_481_600))
  }

  @Test
  func expandsUTCTimestamp() {
  assertMacro(["date": DateMacro.self]) {
      """
      #date("1970-01-01T00:00:00Z", format: .iso8601)
      """
    } expansion: {
      """
      Foundation.Date(timeIntervalSince1970: 0.0)
      """
    }
  }

  @Test
  func expandsOffsetTimestamp() {
    assertMacro {
      """
      #date("2026-06-15T00:00:00+01:00", format: .iso8601)
      """
    } expansion: {
      """
      Foundation.Date(timeIntervalSince1970: 1781478000.0)
      """
    }
  }

  @Test
  func expandsNegativeTimestamp() {
    assertMacro {
      """
      #date("1969-12-31T23:59:59Z", format: .iso8601)
      """
    } expansion: {
      """
      Foundation.Date(timeIntervalSince1970: -1.0)
      """
    }
  }

  @Test
  func expandsFractionalSeconds() {
    assertMacro {
      """
      #date("1970-01-01T00:00:00.125Z", format: .iso8601)
      """
    } expansion: {
      """
      Foundation.Date(timeIntervalSince1970: 0.125)
      """
    }
  }

  @Test
  func expandsDateOnlyWithExplicitTimeZone() {
    assertMacro {
      """
      #date("2026-06-15", format: .iso8601, timeZone: .gmt)
      """
    } expansion: {
      """
      Foundation.Date(timeIntervalSince1970: 1781481600.0)
      """
    }
  }

  @Test
  func expandsDateTimeWithExplicitArgumentTimeZone() {
    assertMacro {
      """
      #date("2026-06-15T00:00:00", format: .iso8601, timeZone: TimeZone(secondsFromGMT: 3600)!)
      """
    } expansion: {
      """
      Foundation.Date(timeIntervalSince1970: 1781478000.0)
      """
    }
  }

  @Test
  func expandsDateOnlyWithIdentifierTimeZone() {
    assertMacro {
      """
      #date("2026-06-15", format: .iso8601, timeZone: Foundation.TimeZone(identifier: "Europe/London")!)
      """
    } expansion: {
      """
      Foundation.Date(timeIntervalSince1970: 1781478000.0)
      """
    }
  }

  @Test
  func warnsWhenDateOnlyDefaultsToUTC() {
    assertMacro {
      """
      #date("2026-06-15", format: .iso8601)
      """
    } diagnostics: {
      """
      #date("2026-06-15", format: .iso8601)
            ┬────────────
            ╰─ ⚠️ date-only literals default to midnight UTC; include an explicit timezone or pass `timeZone:` for consistency
               ✏️ add `timeZone: .gmt`
      """
    } fixes: {
      """
      #date("2026-06-15", format: .iso8601, timeZone: .gmt)
      """
    } expansion: {
      """
      Foundation.Date(timeIntervalSince1970: 1781481600.0)
      """
    }
  }

  @Test
  func warnsWhenStringTimezoneOverridesArgument() {
    assertMacro {
      """
      #date("2026-06-15T00:00:00+01:00", format: .iso8601, timeZone: TimeZone(identifier: "Europe/London"))
      #date(
        "2026-06-15T00:00:00+01:00",
        format: .iso8601, 
        timeZone: TimeZone(identifier: "Europe/London")
      )
      #date(
        "2026-06-15T00:00:00+01:00",
        format: .iso8601, 
        timeZone: TimeZone(identifier: "Europe/London"),
      )
      """
    } diagnostics: {
      """
      #date("2026-06-15T00:00:00+01:00", format: .iso8601, timeZone: TimeZone(identifier: "Europe/London"))
                                                           ┬──────────────────────────────────────────────
                                                           ╰─ ⚠️ 'timeZone' is ignored because the date string contains a timezone
                                                              ✏️ Remove 'timeZone: TimeZone(identifier: "Europe/London")'
      #date(
        "2026-06-15T00:00:00+01:00",
        format: .iso8601, 
        timeZone: TimeZone(identifier: "Europe/London")
        ┬──────────────────────────────────────────────
        ╰─ ⚠️ 'timeZone' is ignored because the date string contains a timezone
           ✏️ Remove 'timeZone: TimeZone(identifier: "Europe/London")'
      )
      #date(
        "2026-06-15T00:00:00+01:00",
        format: .iso8601, 
        timeZone: TimeZone(identifier: "Europe/London"),
        ┬───────────────────────────────────────────────
        ╰─ ⚠️ 'timeZone' is ignored because the date string contains a timezone
           ✏️ Remove 'timeZone: TimeZone(identifier: "Europe/London"),'
      )
      """
    } fixes: {
      """
      #date("2026-06-15T00:00:00+01:00", format: .iso8601)
      #date(
        "2026-06-15T00:00:00+01:00",
        format: .iso8601
      )
      #date(
        "2026-06-15T00:00:00+01:00",
        format: .iso8601, 
      )
      """
    } expansion: {
      """
      Foundation.Date(timeIntervalSince1970: 1781478000.0)
      Foundation.Date(timeIntervalSince1970: 1781478000.0)
      Foundation.Date(timeIntervalSince1970: 1781478000.0)
      """
    }
  }

  @Test
  func warnsOnlyForCurrentTimeZoneWhenStringHasNoTimeZone() {
    assertMacro {
      """
      #date("2026-06-15T00:00:00", format: .iso8601, timeZone: .current)
      """
    } diagnostics: {
      """
      #date("2026-06-15T00:00:00", format: .iso8601, timeZone: .current)
                                                     ┬─────────────────
                                                     ╰─ ⚠️ this timezone is machine-dependent and may produce different timestamps across environments
                                                        ✏️ Replace '.current' with 'TimeZone(identifier: "\(TimeZone.current.identifier)")'
      """
    } fixes: {
      """
      #date("2026-06-15T00:00:00", format: .iso8601, timeZone: TimeZone(identifier: "\(TimeZone.current.identifier)"))
      """
    } expansion: {
      """
      Foundation.Date(timeIntervalSince1970: 1781478000.0)
      """
    }
  }

  @Test
  func warnsForCurrentTimeZoneAndIgnoredArgument() {
    assertMacro {
      """
      #date("2026-06-15T00:00:00Z", format: .iso8601, timeZone: .current)
      """
    } diagnostics: {
      """
      #date("2026-06-15T00:00:00Z", format: .iso8601, timeZone: .current)
                                                      ┬─────────────────
                                                      ├─ ⚠️ this timezone is machine-dependent and may produce different timestamps across environments
                                                      │  ✏️ Replace '.current' with 'TimeZone(identifier: "\(TimeZone.current.identifier)")'
                                                      ╰─ ⚠️ 'timeZone' is ignored because the date string contains a timezone
                                                         ✏️ Remove 'timeZone: .current'
      """
    } fixes: {
      """
      #date("2026-06-15T00:00:00Z", format: .iso8601, timeZone: TimeZone(identifier: "Europe/London"))
      """
    } expansion: {
      """
      Foundation.Date(timeIntervalSince1970: 1781481600.0)
      """
    }
  }

  @Test
  func rejectsDateOnlyWithTrailingZ() {
    assertMacro {
      """
      #date("2026-06-15Z", format: .iso8601)
      """
    } diagnostics: {
      """
      #date("2026-06-15Z", format: .iso8601)
            ┬─────────────
            ╰─ 🛑 invalid ISO-8601 date literal
      """
    }
  }

  @Test
  func rejectsInterpolatedString() {
    assertMacro {
      #"""
      #date("2026-\(month)-15", format: .iso8601)
      """#
    } diagnostics: {
      #"""
      #date("2026-\(month)-15", format: .iso8601)
            ┬──────────────────
            ╰─ 🛑 `#date` requires a static string
      """#
    }
  }

  @Test
  func rejectsUnsupportedFormat() {
    assertMacro {
      """
      #date("2026-06-15", format: .custom)
      """
    } diagnostics: {
      """
      #date("2026-06-15", format: .custom)
                          ┬──────────────
                          ╰─ 🛑 invalid format value
      """
    }
  }

  @Test
  func rejectsMissingFormatLabel() {
    assertMacro {
      """
      #date("2026-06-15", .iso8601)
      """
    } diagnostics: {
      """
      #date("2026-06-15", .iso8601)
                          ┬───────
                          ╰─ 🛑 `#date` requires the second argument to be labelled `format:`
      """
    }
  }

  @Test
  func rejectsDateTimeWithoutTimeZone() {
    assertMacro {
      """
      #date("2026-06-15T00:00:00", format: .iso8601)
      """
    } diagnostics: {
      """
      #date("2026-06-15T00:00:00", format: .iso8601)
            ┬─────────────────────
            ╰─ 🛑 invalid ISO-8601 date literal
      """
    }
  }

  @Test
  func rejectsUnsupportedTimeZone() {
    assertMacro {
      """
      #date("2026-06-15", format: .iso8601, timeZone: makeTimeZone())
      """
    } diagnostics: {
      """
      #date("2026-06-15", format: .iso8601, timeZone: makeTimeZone())
                                            ┬───────────────────────
                                            ╰─ 🛑 `#date` can only evaluate statically recognizable `TimeZone` expressions
      """
    }
  }

  @Test
  func rejectsInvalidTimeZoneInitializerResult() {
    assertMacro {
      """
      #date("2026-06-15", format: .iso8601, timeZone: TimeZone(identifier: "Not/AZone")!)
      """
    } diagnostics: {
      """
      #date("2026-06-15", format: .iso8601, timeZone: TimeZone(identifier: "Not/AZone")!)
                                            ┬───────────────────────────────────────────
                                            ╰─ 🛑 invalid timezone value
      """
    }
  }

  @Test
  func rejectsInvalidCalendarDate() {
    assertMacro {
      """
      #date("2026-02-30", format: .iso8601)
      """
    } diagnostics: {
      """
      #date("2026-02-30", format: .iso8601)
            ┬────────────
            ╰─ 🛑 invalid ISO-8601 date literal
      """
    }
  }
}
