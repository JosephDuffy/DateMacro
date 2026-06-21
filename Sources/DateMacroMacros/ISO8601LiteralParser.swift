import Foundation

struct ParsedDate {
  let date: Date
  let usedStringTimeZone: Bool
  let defaultedDateOnlyToUTC: Bool
}

enum ISO8601LiteralParser {
  static func parse(_ string: String, timeZone: TimeZone?) throws -> ParsedDate {
    if let dateOnly = try? DateOnlyParser(string: string).parse() {
      let resolvedTimeZone = timeZone ?? TimeZone(secondsFromGMT: 0)!
      return ParsedDate(
        date: try makeDate(
          year: dateOnly.year,
          month: dateOnly.month,
          day: dateOnly.day,
          hour: 0,
          minute: 0,
          second: 0,
          nanosecond: 0,
          timeZone: resolvedTimeZone
        ),
        usedStringTimeZone: false,
        defaultedDateOnlyToUTC: timeZone == nil
      )
    }

      let date = try Date(string, strategy: .iso8601)
      return ParsedDate(date: date, usedStringTimeZone: true, defaultedDateOnlyToUTC: false)
  }

  private static func makeDate(
    year: Int,
    month: Int,
    day: Int,
    hour: Int,
    minute: Int,
    second: Int,
    nanosecond: Int,
    timeZone: TimeZone
  ) throws -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone

    var components = DateComponents()
    components.calendar = calendar
    components.timeZone = timeZone
    components.year = year
    components.month = month
    components.day = day
    components.hour = hour
    components.minute = minute
    components.second = second
    components.nanosecond = nanosecond

    guard let date = calendar.date(from: components),
      calendar.component(.year, from: date) == year,
      calendar.component(.month, from: date) == month,
      calendar.component(.day, from: date) == day,
      calendar.component(.hour, from: date) == hour,
      calendar.component(.minute, from: date) == minute,
      calendar.component(.second, from: date) == second
    else {
      throw ISO8601LiteralParserError.invalid
    }

    return date
  }
}

private struct DateOnlyParser {
  let string: String

  func parse() throws -> DateOnly {
    let scanner = Scanner(string)
    let year = try scanner.int(count: 4)
    try scanner.consume("-")
    let month = try scanner.int(count: 2)
    try scanner.consume("-")
    let day = try scanner.int(count: 2)
    try scanner.end()

    return DateOnly(year: year, month: month, day: day)
  }
}

private struct DateTimeParser {
  let string: String

  func parse() throws -> DateTime {
    let scanner = Scanner(string)
    let year = try scanner.int(count: 4)
    try scanner.consume("-")
    let month = try scanner.int(count: 2)
    try scanner.consume("-")
    let day = try scanner.int(count: 2)
    try scanner.consume("T")
    let hour = try scanner.int(count: 2)
    try scanner.consume(":")
    let minute = try scanner.int(count: 2)
    try scanner.consume(":")
    let second = try scanner.int(count: 2)

    let nanosecond: Int
    if scanner.consumeIfPresent(".") {
      let fraction = try scanner.digits(maxCount: 9)
      nanosecond = fraction.padding(toLength: 9, withPad: "0", startingAt: 0).integerValue
    } else {
      nanosecond = 0
    }

    let timeZone: TimeZone?
    if scanner.consumeIfPresent("Z") {
      timeZone = TimeZone(secondsFromGMT: 0)!
    } else if scanner.consumeIfPresent("+") {
      timeZone = try scanner.timeZone(sign: 1)
    } else if scanner.consumeIfPresent("-") {
      timeZone = try scanner.timeZone(sign: -1)
    } else {
      timeZone = nil
    }

    try scanner.end()

    return DateTime(
      year: year,
      month: month,
      day: day,
      hour: hour,
      minute: minute,
      second: second,
      nanosecond: nanosecond,
      timeZone: timeZone
    )
  }
}

private struct DateOnly {
  let year: Int
  let month: Int
  let day: Int
}

private struct DateTime {
  let year: Int
  let month: Int
  let day: Int
  let hour: Int
  let minute: Int
  let second: Int
  let nanosecond: Int
  let timeZone: TimeZone?
}

private final class Scanner {
  private let characters: [Character]
  private var index = 0

  init(_ string: String) {
    characters = Array(string)
  }

  func int(count: Int) throws -> Int {
    let digits = try digits(count: count)
    guard let value = Int(digits) else {
      throw ISO8601LiteralParserError.invalid
    }

    return value
  }

  func digits(count: Int) throws -> String {
    guard index + count <= characters.count else {
      throw ISO8601LiteralParserError.invalid
    }

    let result = String(characters[index..<index + count])
    guard result.allSatisfy(\.isNumber) else {
      throw ISO8601LiteralParserError.invalid
    }

    index += count
    return result
  }

  func digits(maxCount: Int) throws -> String {
    let start = index
    while index < characters.count,
      characters[index].isNumber,
      index - start < maxCount
    {
      index += 1
    }

    guard index > start else {
      throw ISO8601LiteralParserError.invalid
    }

    return String(characters[start..<index])
  }

  func consume(_ character: Character) throws {
    guard consumeIfPresent(character) else {
      throw ISO8601LiteralParserError.invalid
    }
  }

  func consumeIfPresent(_ character: Character) -> Bool {
    guard index < characters.count, characters[index] == character else {
      return false
    }

    index += 1
    return true
  }

  func timeZone(sign: Int) throws -> TimeZone {
    let hour = try int(count: 2)
    try consume(":")
    let minute = try int(count: 2)

    guard hour <= 23, minute <= 59 else {
      throw ISO8601LiteralParserError.invalid
    }

    return TimeZone(secondsFromGMT: sign * ((hour * 60 * 60) + (minute * 60)))!
  }

  func end() throws {
    guard index == characters.count else {
      throw ISO8601LiteralParserError.invalid
    }
  }
}

private extension String {
  var integerValue: Int {
    Int(self)!
  }
}

enum ISO8601LiteralParserError: Error {
  case invalid
}
