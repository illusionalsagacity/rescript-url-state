open Vitest

describe("Schema", () => {
  describe("required", () => {
    test(
      "creates a required field with default",
      t => {
        let field = UrlState_Schema.required(~key="page", ~parser=UrlState_Parsers.int, ~default=1)

        t->expect(UrlState_Schema.getKey(field))->Expect.toBe("page")
        t->expect(UrlState_Schema.getDefault(field))->Expect.toBe(1)
      },
    )

    test(
      "getParser returns the parser",
      t => {
        let field = UrlState_Schema.required(~key="count", ~parser=UrlState_Parsers.int, ~default=0)

        let parser = UrlState_Schema.getParser(field)
        t->expect(parser.parse("42"))->Expect.toBe(Some(42))
      },
    )
  })

  describe("optional", () => {
    test(
      "creates an optional field",
      t => {
        let field = UrlState_Schema.optional(~key="search", ~parser=UrlState_Parsers.string)

        t->expect(UrlState_Schema.getKey(field))->Expect.toBe("search")
        t->expect(UrlState_Schema.getDefaultOpt(field))->Expect.toEqual(Some(None))
      },
    )

    test(
      "parser handles option values",
      t => {
        let field = UrlState_Schema.optional(~key="query", ~parser=UrlState_Parsers.string)

        let parser = UrlState_Schema.getParser(field)
        // Parsing returns Some(Some(value)) for present values
        t->expect(parser.parse("test"))->Expect.toEqual(Some(Some("test")))
      },
    )
  })

  describe("requiredArray", () => {
    test(
      "creates a required array field",
      t => {
        let field = UrlState_Schema.requiredArray(
          ~key="tags",
          ~elementParser=UrlState_Parsers.arrayOf(UrlState_Parsers.string),
          ~default=[],
        )

        t->expect(UrlState_Schema.getKey(field))->Expect.toBe("tags")
        t->expect(UrlState_Schema.getDefault(field))->Expect.toEqual([])
      },
    )
  })
})
