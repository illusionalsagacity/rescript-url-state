open Vitest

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
})
