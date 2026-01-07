open Vitest

// Reset helper
let resetState = () => {
  WebAPI.Global.history->WebAPI.History.replaceState(
    ~data=JSON.Encode.null,
    ~unused="",
    ~url="/",
  )
  UrlState_Store.resetCacheForTesting()
}

// Define a test reducer configuration
module TestConfig = {
  type state = {
    page: int,
    perPage: int,
    search: option<string>,
  }

  type action =
    | SetPage(int)
    | SetPerPage(int)
    | SetSearch(option<string>)
    | Reset

  let initial = {page: 1, perPage: 20, search: None}

  let reducer = (state, action) =>
    switch action {
    | SetPage(page) => {...state, page}
    | SetPerPage(perPage) => {...state, perPage}
    | SetSearch(search) => {...state, search}
    | Reset => initial
    }

  type schema = {
    page: UrlState_Schema.required<int>,
    perPage: UrlState_Schema.required<int>,
    search: UrlState_Schema.optional<string>,
  }

  let schema: schema = {
    page: UrlState_Schema.required(~key="page", ~parser=UrlState_Parsers.int, ~default=1),
    perPage: UrlState_Schema.required(~key="perPage", ~parser=UrlState_Parsers.int, ~default=20),
    search: UrlState_Schema.optional(~key="q", ~parser=UrlState_Parsers.string),
  }

  let decode = ({get}: UrlState_Reducer.fieldDecoder, schema: schema): state => {
    page: get(schema.page),
    perPage: get(schema.perPage),
    search: get(schema.search),
  }

  let encode = ({set}: UrlState_Reducer.fieldEncoder, schema: schema, state: state) => {
    [
      set(schema.page, state.page),
      set(schema.perPage, state.perPage),
      set(schema.search, state.search),
    ]->Array.flat
  }

  let updateMode = UrlState_History.Replace
}

module TestReducer = UrlState_Reducer.Make(TestConfig)

// Test component
module TestReducerComponent = {
  @react.component
  let make = (
    ~onState: TestConfig.state => unit,
    ~onDispatch: (TestConfig.action => unit) => unit,
  ) => {
    let (state, dispatch) = TestReducer.use()

    React.useEffect1(() => {
      onState(state)
      onDispatch(dispatch)
      None
    }, [state])

    React.null
  }
}

describe("UrlState_Reducer", () => {
  beforeEach(() => {
    resetState()
  })

  afterEach(() => {
    TestBindings.RTL.cleanup()
  })

  describe("Make functor", () => {
    test(
      "creates module with use hook",
      t => {
        // Just verify the module was created properly
        t->expect(true)->Expect.toBe(true)
      },
    )
  })

  describe("makeDecoder", () => {
    test(
      "get returns parsed value for existing param",
      t => {
        let params = Dict.fromArray([("page", "42")])
        let decoder = TestReducer.makeDecoder(params)

        let result = decoder.get(TestConfig.schema.page)
        t->expect(result)->Expect.toBe(42)
      },
    )

    test(
      "get returns default for missing param",
      t => {
        let params: dict<string> = Dict.make()
        let decoder = TestReducer.makeDecoder(params)

        let result = decoder.get(TestConfig.schema.page)
        t->expect(result)->Expect.toBe(1) // default value
      },
    )

    test(
      "get returns default for invalid value",
      t => {
        let params = Dict.fromArray([("page", "invalid")])
        let decoder = TestReducer.makeDecoder(params)

        let result = decoder.get(TestConfig.schema.page)
        t->expect(result)->Expect.toBe(1) // falls back to default
      },
    )

    test(
      "get returns None for missing optional param",
      t => {
        let params: dict<string> = Dict.make()
        let decoder = TestReducer.makeDecoder(params)

        let result = decoder.get(TestConfig.schema.search)
        t->expect(result)->Expect.toBe(None)
      },
    )

    test(
      "get returns Some for existing optional param",
      t => {
        let params = Dict.fromArray([("q", "hello")])
        let decoder = TestReducer.makeDecoder(params)

        let result = decoder.get(TestConfig.schema.search)
        t->expect(result)->Expect.toEqual(Some("hello"))
      },
    )
  })

  describe("makeEncoder", () => {
    test(
      "set serializes value to array format",
      t => {
        let encoder = TestReducer.makeEncoder()
        let result = encoder.set(TestConfig.schema.page, 42)

        t->expect(result)->Expect.toEqual([("page", ["42"])])
      },
    )

    test(
      "set returns empty array for None optional",
      t => {
        let encoder = TestReducer.makeEncoder()
        let result = encoder.set(TestConfig.schema.search, None)

        t->expect(result)->Expect.toEqual([])
      },
    )

    test(
      "set serializes Some value for optional",
      t => {
        let encoder = TestReducer.makeEncoder()
        let result = encoder.set(TestConfig.schema.search, Some("query"))

        t->expect(result)->Expect.toEqual([("q", ["query"])])
      },
    )
  })

  describe("use hook", () => {
    testAsync(
      "returns initial state and pushes to URL on mount",
      async t => {
        let stateRef = ref(TestConfig.initial)

        let _ = TestBindings.RTL.render(
          <TestReducerComponent onState={s => stateRef := s} onDispatch={_ => ()} />,
        )

        await Promise.resolve()
        await Promise.resolve()

        t->expect(stateRef.contents.page)->Expect.toBe(1)
        t->expect(stateRef.contents.perPage)->Expect.toBe(20)
        t->expect(stateRef.contents.search)->Expect.toBe(None)

        // Should have pushed initial state to URL
        t->expect(UrlState_History.getParam("page"))->Expect.toBe(Some("1"))
        t->expect(UrlState_History.getParam("perPage"))->Expect.toBe(Some("20"))
      },
    )

    testAsync(
      "always starts with initial state (state wins over URL)",
      async t => {
        // Even if URL has different values, Reducer starts with initial state
        WebAPI.Global.history->WebAPI.History.replaceState(
          ~data=JSON.Encode.null,
          ~unused="",
          ~url="/?page=5&perPage=50&q=test",
        )
        UrlState_Store.resetCacheForTesting()

        let stateRef = ref(TestConfig.initial)

        let _ = TestBindings.RTL.render(
          <TestReducerComponent onState={s => stateRef := s} onDispatch={_ => ()} />,
        )

        await Promise.resolve()
        await Promise.resolve()

        // State starts at initial, not URL values (state wins)
        t->expect(stateRef.contents.page)->Expect.toBe(1)
        t->expect(stateRef.contents.perPage)->Expect.toBe(20)
        t->expect(stateRef.contents.search)->Expect.toBe(None)

        // URL is updated to match initial state
        t->expect(UrlState_History.getParam("page"))->Expect.toBe(Some("1"))
      },
    )

    testAsync(
      "dispatch updates URL",
      async t => {
        let dispatchRef: ref<TestConfig.action => unit> = ref(_ => ())

        let _ = TestBindings.RTL.render(
          <TestReducerComponent onState={_ => ()} onDispatch={d => dispatchRef := d} />,
        )

        await Promise.resolve()
        await Promise.resolve()

        // Dispatch action
        dispatchRef.contents(SetPage(10))

        await Promise.resolve()

        t->expect(UrlState_History.getParam("page"))->Expect.toBe(Some("10"))
      },
    )

    testAsync(
      "dispatch with optional value updates URL",
      async t => {
        let dispatchRef: ref<TestConfig.action => unit> = ref(_ => ())

        let _ = TestBindings.RTL.render(
          <TestReducerComponent onState={_ => ()} onDispatch={d => dispatchRef := d} />,
        )

        await Promise.resolve()
        await Promise.resolve()

        dispatchRef.contents(SetSearch(Some("hello")))

        await Promise.resolve()

        t->expect(UrlState_History.getParam("q"))->Expect.toBe(Some("hello"))
      },
    )

    testAsync(
      "Reset action restores initial state after changes",
      async t => {
        let stateRef = ref(TestConfig.initial)
        let dispatchRef: ref<TestConfig.action => unit> = ref(_ => ())

        let _ = TestBindings.RTL.render(
          <TestReducerComponent onState={s => stateRef := s} onDispatch={d => dispatchRef := d} />,
        )

        await Promise.resolve()
        await Promise.resolve()

        // Change state via dispatch
        dispatchRef.contents(SetPage(5))
        await Promise.resolve()
        dispatchRef.contents(SetPerPage(50))
        await Promise.resolve()

        // Verify changed state
        t->expect(stateRef.contents.page)->Expect.toBe(5)
        t->expect(stateRef.contents.perPage)->Expect.toBe(50)

        // Dispatch Reset
        dispatchRef.contents(Reset)
        await Promise.resolve()

        // State and URL should reflect initial values
        t->expect(stateRef.contents.page)->Expect.toBe(1)
        t->expect(stateRef.contents.perPage)->Expect.toBe(20)
        t->expect(UrlState_History.getParam("page"))->Expect.toBe(Some("1"))
        t->expect(UrlState_History.getParam("perPage"))->Expect.toBe(Some("20"))
      },
    )
  })

  describe("full encode/decode cycle", () => {
    test(
      "encode then decode preserves state",
      t => {
        let original: TestConfig.state = {page: 42, perPage: 100, search: Some("query")}

        // Encode
        let encoder = TestReducer.makeEncoder()
        let params = TestConfig.encode(encoder, TestConfig.schema, original)

        // Convert to dict for decoding
        let paramsDict =
          params
          ->Array.map(((k, v)) => (k, v->Array.get(0)->Option.getOr("")))
          ->Dict.fromArray

        // Decode
        let decoder = TestReducer.makeDecoder(paramsDict)
        let decoded = TestConfig.decode(decoder, TestConfig.schema)

        t->expect(decoded.page)->Expect.toBe(original.page)
        t->expect(decoded.perPage)->Expect.toBe(original.perPage)
        t->expect(decoded.search)->Expect.toEqual(original.search)
      },
    )
  })
})
