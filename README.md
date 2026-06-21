#  DateMacro

DateMacro provides a `#date` macro, which parses date strings and produces a `Date` value initialised with the time since 1970, moving the validate to compile-time.

## Usage

The main use case is parsing ISO 8601 dates.

```swift
// Produces Foundation.Date(timeIntervalSince1970: 1617888663.0)
#date("2021-04-08T13:31:03Z", format: .iso8601)

// Produces Foundation.Date(timeIntervalSince1970: 1673947822.0)
#date("2023-01-17T01:30:22-08:00", format: .iso8601)
```

Support for date-only values is possible, defaulting to midnight in the provided timezone.

```swift
// Produces Foundation.Date(timeIntervalSince1970: 766450800.0)
#date("1994-04-16", format: .iso8601, timeZone: TimeZone(identifier: "Europe/London"))

// Produces Foundation.Date(timeIntervalSince1970: 872319600.0)
#date("1997-08-23", format: .iso8601, timeZone: TimeZone(abbreviation: "PST"))
```

Ambiguous or invalid configurations are not supported.

```swift
#date(
    "2026-06-15T00:00:00+01:00",
    format: .iso8601,
    timeZone: TimeZone(identifier: "Europe/London"),
    ┬───────────────────────────────────────────────
    ╰─ ⚠️ 'timeZone' is ignored because the date string contains a timezone
       ✏️ Remove 'timeZone: TimeZone(identifier: "Europe/London"),'
)

#date(
    "2026-06-15T00:00:00",
    format: .iso8601,
    timeZone: .current,
    ┬─────────────────
    ╰─ ⚠️ this timezone is machine-dependent and may produce different timestamps across environments
       ✏️ Replace '.current' with 'TimeZone(identifier: "Europe/London")'
)
// FixIt is based on the timezone of the machine the macro is run on.
```
