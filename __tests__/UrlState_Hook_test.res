open Vitest

// Reset state helper
let resetState = () => {
  WebAPI.Global.history->WebAPI.History.replaceState(
    ~data=JSON.Encode.null,
    ~unused="",
    ~url="/",
  )
  UrlState_Store.resetCacheForTesting()
}

// Test component that uses useQueryParam
module TestRequiredComponent = {
  @react.component
  let make = (~field: UrlState_Schema.required<int>, ~onRender: (int, int => unit) => unit) => {
    let (value, setValue) = UrlState_Hook.useQueryParam(field)
    React.useEffect1(() => {
      onRender(value, setValue)
      None
    }, [value])
    <div> {React.int(value)} </div>
  }
}

// Test component for optional fields
module TestOptionalComponent = {
  @react.component
  let make = (
    ~field: UrlState_Schema.optional<string>,
    ~onRender: (option<string>, option<string> => unit) => unit,
  ) => {
    let (value, setValue) = UrlState_Hook.useQueryParamOpt(field)
    React.useEffect1(() => {
      onRender(value, setValue)
      None
    }, [value])
    <div>
      {switch value {
      | Some(s) => React.string(s)
      | None => React.string("none")
      }}
    </div>
  }
}

describe("UrlState_Hook", () => {
  beforeEach(() => {
    resetState()
  })

  afterEach(() => {
    TestBindings.RTL.cleanup()
  })

  describe("useQueryParam", () => {
    test(
      "returns default value when param not in URL",
      t => {
        let field = UrlState_Schema.required(~key="page", ~parser=UrlState_Parsers.int, ~default=1)
        let rendered = ref(0)

        let _ = TestBindings.RTL.render(
          <TestRequiredComponent field onRender={(v, _) => rendered := v} />,
        )

        t->expect(rendered.contents)->Expect.toBe(1)
      },
    )

    test(
      "returns parsed value from URL",
      t => {
        WebAPI.Global.history->WebAPI.History.replaceState(
          ~data=JSON.Encode.null,
          ~unused="",
          ~url="/?page=5",
        )
        UrlState_Store.resetCacheForTesting()

        let field = UrlState_Schema.required(~key="page", ~parser=UrlState_Parsers.int, ~default=1)
        let rendered = ref(0)

        let _ = TestBindings.RTL.render(
          <TestRequiredComponent field onRender={(v, _) => rendered := v} />,
        )

        t->expect(rendered.contents)->Expect.toBe(5)
      },
    )

    test(
      "falls back to default for invalid value",
      t => {
        WebAPI.Global.history->WebAPI.History.replaceState(
          ~data=JSON.Encode.null,
          ~unused="",
          ~url="/?page=invalid",
        )
        UrlState_Store.resetCacheForTesting()

        let field = UrlState_Schema.required(~key="page", ~parser=UrlState_Parsers.int, ~default=1)
        let rendered = ref(0)

        let _ = TestBindings.RTL.render(
          <TestRequiredComponent field onRender={(v, _) => rendered := v} />,
        )

        t->expect(rendered.contents)->Expect.toBe(1)
      },
    )

    testAsync(
      "setValue updates URL",
      async t => {
        let field = UrlState_Schema.required(~key="page", ~parser=UrlState_Parsers.int, ~default=1)
        let setValueRef: ref<int => unit> = ref(_ => ())

        let _ = TestBindings.RTL.render(
          <TestRequiredComponent field onRender={(_, sv) => setValueRef := sv} />,
        )

        await Promise.resolve()

        // Call setter
        setValueRef.contents(5)

        await Promise.resolve()

        t->expect(UrlState_History.getParam("page"))->Expect.toBe(Some("5"))
      },
    )

    testAsync(
      "pushes default to URL on mount when not present",
      async t => {
        let field = UrlState_Schema.required(~key="page", ~parser=UrlState_Parsers.int, ~default=1)

        let _ = TestBindings.RTL.render(
          <TestRequiredComponent field onRender={(_, _) => ()} />,
        )

        // Wait for effect to run
        await Promise.resolve()
        await Promise.resolve()

        t->expect(UrlState_History.getParam("page"))->Expect.toBe(Some("1"))
      },
    )

    testAsync(
      "does not overwrite existing URL value on mount",
      async t => {
        WebAPI.Global.history->WebAPI.History.replaceState(
          ~data=JSON.Encode.null,
          ~unused="",
          ~url="/?page=10",
        )
        UrlState_Store.resetCacheForTesting()

        let field = UrlState_Schema.required(~key="page", ~parser=UrlState_Parsers.int, ~default=1)

        let _ = TestBindings.RTL.render(
          <TestRequiredComponent field onRender={(_, _) => ()} />,
        )

        await Promise.resolve()

        // Should keep the URL value, not replace with default
        t->expect(UrlState_History.getParam("page"))->Expect.toBe(Some("10"))
      },
    )
  })

  describe("useQueryParamOpt", () => {
    testAsync(
      "returns None when param not in URL",
      async t => {
        let field = UrlState_Schema.optional(~key="q", ~parser=UrlState_Parsers.string)
        let rendered: ref<option<string>> = ref(Some("initial"))

        let _ = TestBindings.RTL.render(
          <TestOptionalComponent field onRender={(v, _) => rendered := v} />,
        )

        await Promise.resolve()

        t->expect(rendered.contents)->Expect.toEqual(None)
      },
    )

    test(
      "returns Some for existing param",
      t => {
        WebAPI.Global.history->WebAPI.History.replaceState(
          ~data=JSON.Encode.null,
          ~unused="",
          ~url="/?q=search",
        )
        UrlState_Store.resetCacheForTesting()

        let field = UrlState_Schema.optional(~key="q", ~parser=UrlState_Parsers.string)
        let rendered: ref<option<string>> = ref(None)

        let _ = TestBindings.RTL.render(
          <TestOptionalComponent field onRender={(v, _) => rendered := v} />,
        )

        t->expect(rendered.contents)->Expect.toEqual(Some("search"))
      },
    )

    testAsync(
      "setValue with Some updates URL",
      async t => {
        let field = UrlState_Schema.optional(~key="q", ~parser=UrlState_Parsers.string)
        let setValueRef: ref<option<string> => unit> = ref(_ => ())

        let _ = TestBindings.RTL.render(
          <TestOptionalComponent field onRender={(_, sv) => setValueRef := sv} />,
        )

        await Promise.resolve()

        setValueRef.contents(Some("hello"))

        await Promise.resolve()

        t->expect(UrlState_History.getParam("q"))->Expect.toBe(Some("hello"))
      },
    )
  })

  describe("options.mode", () => {
    // Test component with options
    module OptionsComponent = {
      @react.component
      let make = (~field, ~mode, ~onMount) => {
        let (_, setValue) = UrlState_Hook.useQueryParam(field, ~options={mode: mode})

        React.useEffect0(() => {
          onMount(setValue)
          None
        })

        React.null
      }
    }

    testAsync(
      "Replace mode updates URL",
      async t => {
        let field = UrlState_Schema.required(~key="page", ~parser=UrlState_Parsers.int, ~default=1)
        let setValueRef: ref<int => unit> = ref(_ => ())

        let _ = TestBindings.RTL.render(
          <OptionsComponent field mode=Replace onMount={sv => setValueRef := sv} />,
        )

        await Promise.resolve()

        setValueRef.contents(5)

        await Promise.resolve()

        t->expect(UrlState_History.getParam("page"))->Expect.toBe(Some("5"))
      },
    )

    testAsync(
      "Push mode updates URL",
      async t => {
        let field = UrlState_Schema.required(~key="page", ~parser=UrlState_Parsers.int, ~default=1)
        let setValueRef: ref<int => unit> = ref(_ => ())

        let _ = TestBindings.RTL.render(
          <OptionsComponent field mode=Push onMount={sv => setValueRef := sv} />,
        )

        await Promise.resolve()

        setValueRef.contents(10)

        await Promise.resolve()

        t->expect(UrlState_History.getParam("page"))->Expect.toBe(Some("10"))
      },
    )
  })

  describe("setValue preserves other params", () => {
    testAsync(
      "updating one param preserves others",
      async t => {
        WebAPI.Global.history->WebAPI.History.replaceState(
          ~data=JSON.Encode.null,
          ~unused="",
          ~url="/?page=1&sort=date",
        )
        UrlState_Store.resetCacheForTesting()

        let field = UrlState_Schema.required(~key="page", ~parser=UrlState_Parsers.int, ~default=1)
        let setValueRef: ref<int => unit> = ref(_ => ())

        let _ = TestBindings.RTL.render(
          <TestRequiredComponent field onRender={(_, sv) => setValueRef := sv} />,
        )

        await Promise.resolve()

        setValueRef.contents(5)

        await Promise.resolve()

        // Page should update, sort should be preserved
        t->expect(UrlState_History.getParam("page"))->Expect.toBe(Some("5"))
        t->expect(UrlState_History.getParam("sort"))->Expect.toBe(Some("date"))
      },
    )
  })
})
