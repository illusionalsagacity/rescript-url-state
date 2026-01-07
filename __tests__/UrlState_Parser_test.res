open Vitest

describe("Parser", () => {
  describe("make", () => {
    test(
      "creates a parser with default equality",
      t => {
        let parser = UrlState_Parser.make(~parse=s => Some(s), ~serialize=s => s)

        t->expect(parser.parse("test"))->Expect.toBe(Some("test"))
        t->expect(parser.serialize("test"))->Expect.toBe("test")
        t->expect(parser.eq("a", "a"))->Expect.toBe(true)
        t->expect(parser.eq("a", "b"))->Expect.toBe(false)
      },
    )

    test(
      "creates a parser with custom equality",
      t => {
        let parser = UrlState_Parser.make(
          ~parse=s => Int.fromString(s),
          ~serialize=i => Int.toString(i),
          ~eq=(a, b) => Int.mod(a, 2) == Int.mod(b, 2), // Same parity
        )

        t->expect(parser.eq(2, 4))->Expect.toBe(true)
        t->expect(parser.eq(2, 3))->Expect.toBe(false)
      },
    )
  })

  describe("map", () => {
    test(
      "transforms parser values",
      t => {
        let intParser = UrlState_Parser.make(
          ~parse=s => Int.fromString(s),
          ~serialize=i => Int.toString(i),
        )

        // Map int to string representation with prefix
        let prefixedParser =
          intParser->UrlState_Parser.map(
            i => `#${Int.toString(i)}`,
            s => Int.fromString(String.slice(s, ~start=1, ~end=String.length(s)))->Option.getOr(0),
          )

        t->expect(prefixedParser.parse("42"))->Expect.toBe(Some("#42"))
        t->expect(prefixedParser.serialize("#42"))->Expect.toBe("42")
      },
    )
  })
})
