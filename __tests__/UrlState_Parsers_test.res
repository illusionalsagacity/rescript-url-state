open Vitest

// Type for json parser tests
type person = {name: string, age: int}

describe("Parsers", () => {
  describe("string", () => {
    test(
      "parses any string",
      t => {
        t->expect(UrlState_Parsers.string.parse("hello"))->Expect.toBe(Some("hello"))
        t->expect(UrlState_Parsers.string.parse(""))->Expect.toBe(Some(""))
      },
    )

    test(
      "serializes strings",
      t => {
        t->expect(UrlState_Parsers.string.serialize("hello"))->Expect.toBe("hello")
      },
    )
  })

  describe("int", () => {
    test(
      "parses valid integers",
      t => {
        t->expect(UrlState_Parsers.int.parse("42"))->Expect.toBe(Some(42))
        t->expect(UrlState_Parsers.int.parse("-123"))->Expect.toBe(Some(-123))
        t->expect(UrlState_Parsers.int.parse("0"))->Expect.toBe(Some(0))
      },
    )

    test(
      "returns None for invalid integers",
      t => {
        t->expect(UrlState_Parsers.int.parse("abc"))->Expect.toBe(None)
        t->expect(UrlState_Parsers.int.parse("12.5"))->Expect.toBe(None)
        t->expect(UrlState_Parsers.int.parse(""))->Expect.toBe(None)
      },
    )

    test(
      "serializes integers",
      t => {
        t->expect(UrlState_Parsers.int.serialize(42))->Expect.toBe("42")
        t->expect(UrlState_Parsers.int.serialize(-123))->Expect.toBe("-123")
      },
    )
  })

  describe("float", () => {
    test(
      "parses valid floats",
      t => {
        t->expect(UrlState_Parsers.float.parse("42.5"))->Expect.toBe(Some(42.5))
        t->expect(UrlState_Parsers.float.parse("-123.456"))->Expect.toBe(Some(-123.456))
        t->expect(UrlState_Parsers.float.parse("0"))->Expect.toBe(Some(0.0))
      },
    )

    test(
      "returns None for invalid floats",
      t => {
        t->expect(UrlState_Parsers.float.parse("abc"))->Expect.toBe(None)
        t->expect(UrlState_Parsers.float.parse(""))->Expect.toBe(None)
      },
    )

    test(
      "serializes floats",
      t => {
        t->expect(UrlState_Parsers.float.serialize(42.5))->Expect.toBe("42.5")
      },
    )
  })

  describe("bool", () => {
    test(
      "parses true values",
      t => {
        t->expect(UrlState_Parsers.bool.parse("true"))->Expect.toBe(Some(true))
        t->expect(UrlState_Parsers.bool.parse("1"))->Expect.toBe(Some(true))
      },
    )

    test(
      "parses false values",
      t => {
        t->expect(UrlState_Parsers.bool.parse("false"))->Expect.toBe(Some(false))
        t->expect(UrlState_Parsers.bool.parse("0"))->Expect.toBe(Some(false))
      },
    )

    test(
      "returns None for invalid booleans",
      t => {
        t->expect(UrlState_Parsers.bool.parse("yes"))->Expect.toBe(None)
        t->expect(UrlState_Parsers.bool.parse(""))->Expect.toBe(None)
      },
    )

    test(
      "serializes booleans",
      t => {
        t->expect(UrlState_Parsers.bool.serialize(true))->Expect.toBe("true")
        t->expect(UrlState_Parsers.bool.serialize(false))->Expect.toBe("false")
      },
    )
  })

  describe("stringLiteral", () => {
    test(
      "parses valid literals",
      t => {
        let parser = UrlState_Parsers.stringLiteral(["asc", "desc"])
        t->expect(parser.parse("asc"))->Expect.toBe(Some("asc"))
        t->expect(parser.parse("desc"))->Expect.toBe(Some("desc"))
      },
    )

    test(
      "returns None for invalid literals",
      t => {
        let parser = UrlState_Parsers.stringLiteral(["asc", "desc"])
        t->expect(parser.parse("invalid"))->Expect.toBe(None)
        t->expect(parser.parse(""))->Expect.toBe(None)
      },
    )
  })

  describe("arrayWithSeparator", () => {
    test(
      "parses comma-separated arrays",
      t => {
        let parser = UrlState_Parsers.arrayWithSeparator(UrlState_Parsers.int)
        t->expect(parser.parse("1,2,3"))->Expect.toEqual(Some([1, 2, 3]))
        t->expect(parser.parse("42"))->Expect.toEqual(Some([42]))
        t->expect(parser.parse(""))->Expect.toEqual(Some([]))
      },
    )

    test(
      "returns None if any element fails to parse",
      t => {
        let parser = UrlState_Parsers.arrayWithSeparator(UrlState_Parsers.int)
        t->expect(parser.parse("1,abc,3"))->Expect.toBe(None)
      },
    )

    test(
      "serializes arrays with separator",
      t => {
        let parser = UrlState_Parsers.arrayWithSeparator(UrlState_Parsers.int)
        t->expect(parser.serialize([1, 2, 3]))->Expect.toBe("1,2,3")
        t->expect(parser.serialize([]))->Expect.toBe("")
      },
    )

    test(
      "uses custom separator",
      t => {
        let parser = UrlState_Parsers.arrayWithSeparator(UrlState_Parsers.string, ~separator=";")
        t->expect(parser.parse("a;b;c"))->Expect.toEqual(Some(["a", "b", "c"]))
        t->expect(parser.serialize(["a", "b", "c"]))->Expect.toBe("a;b;c")
      },
    )
  })

  describe("date", () => {
    test(
      "parses valid ISO date string",
      t => {
        let result = UrlState_Parsers.date.parse("2024-01-15T10:30:00.000Z")
        switch result {
        | Some(d) =>
          t->expect(d->Date.getUTCFullYear)->Expect.toBe(2024)
          t->expect(d->Date.getUTCMonth)->Expect.toBe(0) // January is 0
          t->expect(d->Date.getUTCDate)->Expect.toBe(15)
        | None => t->expect(true)->Expect.toBe(false)
        }
      },
    )

    test(
      "returns None for invalid date string",
      t => {
        t->expect(UrlState_Parsers.date.parse("not-a-date"))->Expect.toBe(None)
        t->expect(UrlState_Parsers.date.parse(""))->Expect.toBe(None)
        t->expect(UrlState_Parsers.date.parse("invalid"))->Expect.toBe(None)
      },
    )

    test(
      "serializes to ISO string",
      t => {
        let d = Date.fromString("2024-01-15T10:30:00.000Z")
        let serialized = UrlState_Parsers.date.serialize(d)
        t->expect(serialized)->Expect.toBe("2024-01-15T10:30:00.000Z")
      },
    )

    test(
      "equality compares by timestamp",
      t => {
        let d1 = Date.fromString("2024-01-15T10:30:00.000Z")
        let d2 = Date.fromString("2024-01-15T10:30:00.000Z")
        let d3 = Date.fromString("2024-01-16T10:30:00.000Z")

        t->expect(UrlState_Parsers.date.eq(d1, d2))->Expect.toBe(true)
        t->expect(UrlState_Parsers.date.eq(d1, d3))->Expect.toBe(false)
      },
    )

    test(
      "roundtrip parse -> serialize -> parse",
      t => {
        let original = "2024-06-20T15:45:30.123Z"
        switch UrlState_Parsers.date.parse(original) {
        | Some(d) =>
          let serialized = UrlState_Parsers.date.serialize(d)
          switch UrlState_Parsers.date.parse(serialized) {
          | Some(d2) => t->expect(d->Date.getTime)->Expect.toBe(d2->Date.getTime)
          | None => t->expect(true)->Expect.toBe(false)
          }
        | None => t->expect(true)->Expect.toBe(false)
        }
      },
    )
  })

  describe("isoDate", () => {
    test(
      "parses YYYY-MM-DD format",
      t => {
        let result = UrlState_Parsers.isoDate.parse("2024-01-15")
        switch result {
        | Some(d) =>
          t->expect(d->Date.getUTCFullYear)->Expect.toBe(2024)
          t->expect(d->Date.getUTCMonth)->Expect.toBe(0)
          t->expect(d->Date.getUTCDate)->Expect.toBe(15)
        | None => t->expect(true)->Expect.toBe(false)
        }
      },
    )

    test(
      "returns None for invalid date format",
      t => {
        t->expect(UrlState_Parsers.isoDate.parse("not-a-date"))->Expect.toBe(None)
        t->expect(UrlState_Parsers.isoDate.parse(""))->Expect.toBe(None)
      },
    )

    test(
      "serializes to YYYY-MM-DD format",
      t => {
        let d = Date.fromString("2024-01-15T00:00:00.000Z")
        t->expect(UrlState_Parsers.isoDate.serialize(d))->Expect.toBe("2024-01-15")
      },
    )

    test(
      "strips time component on serialize",
      t => {
        let d = Date.fromString("2024-01-15T23:59:59.999Z")
        t->expect(UrlState_Parsers.isoDate.serialize(d))->Expect.toBe("2024-01-15")
      },
    )

    test(
      "roundtrip preserves date",
      t => {
        let original = "2024-06-20"
        switch UrlState_Parsers.isoDate.parse(original) {
        | Some(d) =>
          let serialized = UrlState_Parsers.isoDate.serialize(d)
          t->expect(serialized)->Expect.toBe(original)
        | None => t->expect(true)->Expect.toBe(false)
        }
      },
    )
  })

  describe("json", () => {
    let personDecoder = (json: JSON.t): option<person> => {
      switch json {
      | JSON.Object(dict) =>
        switch (dict->Dict.get("name"), dict->Dict.get("age")) {
        | (Some(JSON.String(name)), Some(JSON.Number(age))) =>
          Some({name, age: Float.toInt(age)})
        | _ => None
        }
      | _ => None
      }
    }

    let personEncoder = (p: person): JSON.t => {
      JSON.Object(
        Dict.fromArray([
          ("name", JSON.String(p.name)),
          ("age", JSON.Number(Int.toFloat(p.age))),
        ]),
      )
    }

    test(
      "parses valid JSON",
      t => {
        let parser = UrlState_Parsers.json(personDecoder, personEncoder)
        let result = parser.parse(`{"name":"Alice","age":30}`)
        t->expect(result)->Expect.toEqual(Some({name: "Alice", age: 30}))
      },
    )

    test(
      "returns None for invalid JSON syntax",
      t => {
        let parser = UrlState_Parsers.json(personDecoder, personEncoder)
        t->expect(parser.parse("not json"))->Expect.toBe(None)
        t->expect(parser.parse("{invalid}"))->Expect.toBe(None)
      },
    )

    test(
      "returns None when decoder fails",
      t => {
        let parser = UrlState_Parsers.json(personDecoder, personEncoder)
        t->expect(parser.parse(`{"name":"Alice"}`))->Expect.toBe(None) // Missing age
        t->expect(parser.parse(`{"age":30}`))->Expect.toBe(None) // Missing name
        t->expect(parser.parse(`[]`))->Expect.toBe(None) // Wrong type
      },
    )

    test(
      "serializes to JSON string",
      t => {
        let parser = UrlState_Parsers.json(personDecoder, personEncoder)
        let serialized = parser.serialize({name: "Bob", age: 25})
        t->expect(serialized)->Expect.toBe(`{"name":"Bob","age":25}`)
      },
    )

    test(
      "equality compares by JSON representation",
      t => {
        let parser = UrlState_Parsers.json(personDecoder, personEncoder)
        let p1 = {name: "Alice", age: 30}
        let p2 = {name: "Alice", age: 30}
        let p3 = {name: "Bob", age: 30}

        t->expect(parser.eq(p1, p2))->Expect.toBe(true)
        t->expect(parser.eq(p1, p3))->Expect.toBe(false)
      },
    )

    test(
      "roundtrip preserves data",
      t => {
        let parser = UrlState_Parsers.json(personDecoder, personEncoder)
        let original = {name: "Charlie", age: 42}
        let serialized = parser.serialize(original)
        let reparsed = parser.parse(serialized)
        t->expect(reparsed)->Expect.toEqual(Some(original))
      },
    )
  })
})
