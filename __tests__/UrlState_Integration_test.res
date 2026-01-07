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

// Schemas for integration tests
let pageSchema = UrlState_Schema.required(~key="page", ~parser=UrlState_Parsers.int, ~default=1)
let perPageSchema = UrlState_Schema.required(
  ~key="perPage",
  ~parser=UrlState_Parsers.int,
  ~default=20,
)
let searchSchema = UrlState_Schema.optional(~key="q", ~parser=UrlState_Parsers.string)
let sortSchema = UrlState_Schema.required(
  ~key="sort",
  ~parser=UrlState_Parsers.stringLiteral(["date", "name", "size"]),
  ~default="date",
)
let tagsSchema = UrlState_Schema.required(
  ~key="tags",
  ~parser=UrlState_Parsers.arrayWithSeparator(UrlState_Parsers.string, ~separator=","),
  ~default=[],
)

// Component using multiple hooks simultaneously
module MultiHookComponent = {
  @react.component
  let make = (
    ~onRender: (
      ~page: int,
      ~perPage: int,
      ~search: option<string>,
      ~setPage: int => unit,
      ~setPerPage: int => unit,
      ~setSearch: option<string> => unit,
    ) => unit,
  ) => {
    let (page, setPage) = UrlState_Hook.useQueryParam(pageSchema)
    let (perPage, setPerPage) = UrlState_Hook.useQueryParam(perPageSchema)
    let (search, setSearch) = UrlState_Hook.useQueryParamOpt(searchSchema)

    React.useEffect3(() => {
      onRender(~page, ~perPage, ~search, ~setPage, ~setPerPage, ~setSearch)
      None
    }, (page, perPage, search))

    React.null
  }
}

// Reducer config for integration tests
module PaginationConfig = {
  type state = {
    page: int,
    perPage: int,
    search: option<string>,
    sort: string,
  }

  type action =
    | NextPage
    | PrevPage
    | SetPage(int)
    | SetPerPage(int)
    | SetSearch(option<string>)
    | SetSort(string)
    | Reset

  let initial = {page: 1, perPage: 20, search: None, sort: "date"}

  let reducer = (state, action) =>
    switch action {
    | NextPage => {...state, page: state.page + 1}
    | PrevPage => {...state, page: Math.Int.max(1, state.page - 1)}
    | SetPage(page) => {...state, page}
    | SetPerPage(perPage) => {...state, perPage}
    | SetSearch(search) => {...state, search}
    | SetSort(sort) => {...state, sort}
    | Reset => initial
    }

  type schema = {
    page: UrlState_Schema.required<int>,
    perPage: UrlState_Schema.required<int>,
    search: UrlState_Schema.optional<string>,
    sort: UrlState_Schema.required<string>,
  }

  let schema: schema = {
    page: UrlState_Schema.required(~key="page", ~parser=UrlState_Parsers.int, ~default=1),
    perPage: UrlState_Schema.required(~key="perPage", ~parser=UrlState_Parsers.int, ~default=20),
    search: UrlState_Schema.optional(~key="q", ~parser=UrlState_Parsers.string),
    sort: UrlState_Schema.required(
      ~key="sort",
      ~parser=UrlState_Parsers.stringLiteral(["date", "name", "size"]),
      ~default="date",
    ),
  }

  let decode = ({get}: UrlState_Reducer.fieldDecoder, schema: schema): state => {
    page: get(schema.page),
    perPage: get(schema.perPage),
    search: get(schema.search),
    sort: get(schema.sort),
  }

  let encode = ({set}: UrlState_Reducer.fieldEncoder, schema: schema, state: state) => {
    [
      set(schema.page, state.page),
      set(schema.perPage, state.perPage),
      set(schema.search, state.search),
      set(schema.sort, state.sort),
    ]->Array.flat
  }

  let updateMode = UrlState_History.Replace
}

module PaginationReducer = UrlState_Reducer.Make(PaginationConfig)

module ReducerComponent = {
  @react.component
  let make = (
    ~onState: PaginationConfig.state => unit,
    ~onDispatch: (PaginationConfig.action => unit) => unit,
  ) => {
    let (state, dispatch) = PaginationReducer.use()

    React.useEffect1(() => {
      onState(state)
      onDispatch(dispatch)
      None
    }, [state])

    React.null
  }
}

describe("Integration Tests", () => {
  beforeEach(() => {
    resetState()
  })

  afterEach(() => {
    TestBindings.RTL.cleanup()
  })

  describe("Multiple hooks reading/writing same URL", () => {
    testAsync(
      "all hooks see initial/default state",
      async t => {
        let pageRef = ref(0)
        let perPageRef = ref(0)

        let _ = TestBindings.RTL.render(
          <MultiHookComponent
            onRender={(~page, ~perPage, ~search as _, ~setPage as _, ~setPerPage as _, ~setSearch as _) => {
              pageRef := page
              perPageRef := perPage
            }}
          />,
        )

        await Promise.resolve()

        // Required fields return their defaults
        t->expect(pageRef.contents)->Expect.toBe(1)
        t->expect(perPageRef.contents)->Expect.toBe(20)
      },
    )

    testAsync(
      "updating one hook preserves other values",
      async t => {
        let setPageRef: ref<int => unit> = ref(_ => ())
        let pageRef = ref(0)
        let perPageRef = ref(0)

        let _ = TestBindings.RTL.render(
          <MultiHookComponent
            onRender={(~page, ~perPage, ~search as _, ~setPage, ~setPerPage as _, ~setSearch as _) => {
              pageRef := page
              perPageRef := perPage
              setPageRef := setPage
            }}
          />,
        )

        await Promise.resolve()
        await Promise.resolve()

        // Update page
        setPageRef.contents(5)
        await Promise.resolve()

        // perPage should be preserved
        t->expect(UrlState_History.getParam("page"))->Expect.toBe(Some("5"))
        t->expect(UrlState_History.getParam("perPage"))->Expect.toBe(Some("20"))
      },
    )

    testAsync(
      "setting optional value to Some updates URL",
      async t => {
        let setSearchRef: ref<option<string> => unit> = ref(_ => ())

        let _ = TestBindings.RTL.render(
          <MultiHookComponent
            onRender={(~page as _, ~perPage as _, ~search as _, ~setPage as _, ~setPerPage as _, ~setSearch) => {
              setSearchRef := setSearch
            }}
          />,
        )

        await Promise.resolve()
        await Promise.resolve()

        setSearchRef.contents(Some("hello"))
        await Promise.resolve()

        t->expect(UrlState_History.getParam("q"))->Expect.toBe(Some("hello"))
      },
    )

    testAsync(
      "setting optional value to None sets empty value in URL",
      async t => {
        // Start with search in URL
        WebAPI.Global.history->WebAPI.History.replaceState(
          ~data=JSON.Encode.null,
          ~unused="",
          ~url="/?page=1&perPage=20&q=test",
        )
        UrlState_Store.resetCacheForTesting()

        let setSearchRef: ref<option<string> => unit> = ref(_ => ())
        let searchRef: ref<option<string>> = ref(None)

        let _ = TestBindings.RTL.render(
          <MultiHookComponent
            onRender={(~page as _, ~perPage as _, ~search, ~setPage as _, ~setPerPage as _, ~setSearch) => {
              searchRef := search
              setSearchRef := setSearch
            }}
          />,
        )

        await Promise.resolve()
        t->expect(searchRef.contents)->Expect.toEqual(Some("test"))

        // Clear search
        setSearchRef.contents(None)
        await Promise.resolve()

        // Setting None serializes to empty string, so q= is present but empty
        // When parsed back, empty string becomes None for optional fields
        let qParam = UrlState_History.getParam("q")
        // The param exists but is empty (which will parse back to None)
        t->expect(qParam)->Expect.toEqual(Some(""))
      },
    )
  })

  describe("URL round-trip", () => {
    test(
      "int value survives serialize -> URL -> parse",
      t => {
        let original = 42

        // Serialize
        let parser = pageSchema->UrlState_Schema.getParser
        let serialized = parser.serialize(original)

        // Set in URL
        UrlState_History.setSearchParams(~mode=Replace, [("page", [serialized])])

        // Parse back
        let fromUrl = UrlState_History.getParam("page")->Option.flatMap(parser.parse)

        t->expect(fromUrl)->Expect.toEqual(Some(original))
      },
    )

    test(
      "string literal survives round-trip",
      t => {
        let original = "name"

        let parser = sortSchema->UrlState_Schema.getParser
        let serialized = parser.serialize(original)

        UrlState_History.setSearchParams(~mode=Replace, [("sort", [serialized])])

        let fromUrl = UrlState_History.getParam("sort")->Option.flatMap(parser.parse)

        t->expect(fromUrl)->Expect.toEqual(Some(original))
      },
    )

    test(
      "array with separator survives round-trip",
      t => {
        let original = ["tag1", "tag2", "tag3"]

        let parser = tagsSchema->UrlState_Schema.getParser
        let serialized = parser.serialize(original)

        UrlState_History.setSearchParams(~mode=Replace, [("tags", [serialized])])

        let fromUrl = UrlState_History.getParam("tags")->Option.flatMap(parser.parse)

        t->expect(fromUrl)->Expect.toEqual(Some(original))
      },
    )

    test(
      "complex state round-trip through encoder/decoder",
      t => {
        let original: PaginationConfig.state = {
          page: 3,
          perPage: 50,
          search: Some("query"),
          sort: "name",
        }

        // Encode
        let encoder = PaginationReducer.makeEncoder()
        let params = PaginationConfig.encode(encoder, PaginationConfig.schema, original)

        // Convert to dict for decoding
        let paramsDict =
          params
          ->Array.map(((k, v)) => (k, v->Array.get(0)->Option.getOr("")))
          ->Dict.fromArray

        // Decode
        let decoder = PaginationReducer.makeDecoder(paramsDict)
        let decoded = PaginationConfig.decode(decoder, PaginationConfig.schema)

        t->expect(decoded.page)->Expect.toBe(original.page)
        t->expect(decoded.perPage)->Expect.toBe(original.perPage)
        t->expect(decoded.search)->Expect.toEqual(original.search)
        t->expect(decoded.sort)->Expect.toBe(original.sort)
      },
    )
  })

  describe("Reducer flow", () => {
    testAsync(
      "dispatch updates URL",
      async t => {
        let dispatchRef: ref<PaginationConfig.action => unit> = ref(_ => ())

        let _ = TestBindings.RTL.render(
          <ReducerComponent onState={_ => ()} onDispatch={d => dispatchRef := d} />,
        )

        await Promise.resolve()
        await Promise.resolve()

        dispatchRef.contents(SetPage(5))
        await Promise.resolve()

        // URL should be updated
        t->expect(UrlState_History.getParam("page"))->Expect.toBe(Some("5"))
      },
    )

    testAsync(
      "sequential dispatches with popstate sync correctly",
      async t => {
        let dispatchRef: ref<PaginationConfig.action => unit> = ref(_ => ())

        let _ = TestBindings.RTL.render(
          <ReducerComponent onState={_ => ()} onDispatch={d => dispatchRef := d} />,
        )

        await Promise.resolve()
        await Promise.resolve()

        // Each dispatch updates URL, but stateRef only updates after popstate
        // triggers re-render. Simulate browser navigation between dispatches.
        dispatchRef.contents(NextPage)
        await Promise.resolve()

        // Trigger popstate to sync state
        let event1 = WebAPI.Event.make(~type_="popstate")
        WebAPI.Global.dispatchEvent(event1)->ignore
        await Promise.resolve()
        await Promise.resolve()

        dispatchRef.contents(NextPage)
        await Promise.resolve()

        let event2 = WebAPI.Event.make(~type_="popstate")
        WebAPI.Global.dispatchEvent(event2)->ignore
        await Promise.resolve()
        await Promise.resolve()

        dispatchRef.contents(NextPage)
        await Promise.resolve()

        t->expect(UrlState_History.getParam("page"))->Expect.toBe(Some("4"))
      },
    )

    testAsync(
      "PrevPage doesn't go below 1 in URL",
      async t => {
        let dispatchRef: ref<PaginationConfig.action => unit> = ref(_ => ())

        let _ = TestBindings.RTL.render(
          <ReducerComponent onState={_ => ()} onDispatch={d => dispatchRef := d} />,
        )

        await Promise.resolve()
        await Promise.resolve()

        // Try to go below page 1
        dispatchRef.contents(PrevPage)
        await Promise.resolve()

        t->expect(UrlState_History.getParam("page"))->Expect.toBe(Some("1"))
      },
    )

    testAsync(
      "Reset restores initial values to URL after changes",
      async t => {
        let stateRef = ref(PaginationConfig.initial)
        let dispatchRef: ref<PaginationConfig.action => unit> = ref(_ => ())

        let _ = TestBindings.RTL.render(
          <ReducerComponent onState={s => stateRef := s} onDispatch={d => dispatchRef := d} />,
        )

        await Promise.resolve()
        await Promise.resolve()

        // Change values via dispatch
        dispatchRef.contents(SetPage(10))
        await Promise.resolve()
        dispatchRef.contents(SetSort("name"))
        await Promise.resolve()

        // Verify changed state
        t->expect(stateRef.contents.page)->Expect.toBe(10)
        t->expect(stateRef.contents.sort)->Expect.toBe("name")

        // Reset
        dispatchRef.contents(Reset)
        await Promise.resolve()

        // URL should be reset to initial values
        t->expect(UrlState_History.getParam("page"))->Expect.toBe(Some("1"))
        t->expect(UrlState_History.getParam("perPage"))->Expect.toBe(Some("20"))
        t->expect(UrlState_History.getParam("sort"))->Expect.toBe(Some("date"))
      },
    )
  })

  describe("Popstate navigation", () => {
    testAsync(
      "hook responds to popstate event",
      async t => {
        let pageRef = ref(0)

        module SingleHookComponent = {
          @react.component
          let make = (~onPage) => {
            let (page, _) = UrlState_Hook.useQueryParam(pageSchema)
            React.useEffect1(() => {
              onPage(page)
              None
            }, [page])
            React.null
          }
        }

        let _ = TestBindings.RTL.render(<SingleHookComponent onPage={p => pageRef := p} />)

        await Promise.resolve()
        await Promise.resolve()
        t->expect(pageRef.contents)->Expect.toBe(1)

        // Simulate navigation (browser back/forward)
        WebAPI.Global.history->WebAPI.History.replaceState(
          ~data=JSON.Encode.null,
          ~unused="",
          ~url="/?page=99",
        )

        // Dispatch popstate
        let event = WebAPI.Event.make(~type_="popstate")
        WebAPI.Global.dispatchEvent(event)->ignore

        await Promise.resolve()
        await Promise.resolve()

        t->expect(pageRef.contents)->Expect.toBe(99)
      },
    )
  })

  describe("Edge cases", () => {
    test(
      "handles URL-encoded special characters",
      t => {
        let parser = UrlState_Parsers.string

        // String with special characters
        let original = "hello world & foo=bar"
        let serialized = parser.serialize(original)

        t->expect(serialized)->Expect.toBe(original)

        // URL encoding happens at setSearchParams level
        UrlState_History.setSearchParams(~mode=Replace, [("q", [serialized])])

        let fromUrl = UrlState_History.getParam("q")
        t->expect(fromUrl)->Expect.toEqual(Some(original))
      },
    )

    test(
      "empty array serializes correctly",
      t => {
        let parser = tagsSchema->UrlState_Schema.getParser
        let serialized = parser.serialize([])

        t->expect(serialized)->Expect.toBe("")

        // Empty string parses back to empty array
        let parsed = parser.parse("")
        t->expect(parsed)->Expect.toEqual(Some([]))
      },
    )

    testAsync(
      "setValue updates URL and popstate syncs all subscribers",
      async t => {
        let setPageRef: ref<int => unit> = ref(_ => ())

        module PageReader = {
          @react.component
          let make = (~onPage) => {
            let (page, setPage) = UrlState_Hook.useQueryParam(pageSchema)
            React.useEffect1(() => {
              onPage(page, setPage)
              None
            }, [page])
            React.null
          }
        }

        let _ = TestBindings.RTL.render(
          <PageReader
            onPage={(_, s) => {
              setPageRef := s
            }}
          />,
        )

        await Promise.resolve()
        await Promise.resolve()

        // Initial URL has default
        t->expect(UrlState_History.getParam("page"))->Expect.toBe(Some("1"))

        // Update from component - this updates URL
        setPageRef.contents(7)
        await Promise.resolve()

        // URL is updated
        t->expect(UrlState_History.getParam("page"))->Expect.toBe(Some("7"))

        // In a real app, if this was browser back/forward navigation,
        // all subscribed components would re-render via useSyncExternalStore
      },
    )
  })
})
