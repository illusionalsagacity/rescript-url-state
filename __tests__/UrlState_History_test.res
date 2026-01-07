open Vitest

// Helper to reset URL state before each test
let resetUrl = () => {
  WebAPI.Global.history->WebAPI.History.replaceState(
    ~data=JSON.Encode.null,
    ~unused="",
    ~url="/",
  )
}

describe("UrlState_History", () => {
  beforeEach(() => {
    resetUrl()
  })

  describe("locationSearch", () => {
    test(
      "returns empty string when no params",
      t => {
        t->expect(UrlState_History.locationSearch())->Expect.toBe("")
      },
    )

    test(
      "returns search string with leading ?",
      t => {
        WebAPI.Global.history->WebAPI.History.replaceState(
          ~data=JSON.Encode.null,
          ~unused="",
          ~url="/?foo=bar",
        )
        t->expect(UrlState_History.locationSearch())->Expect.toBe("?foo=bar")
      },
    )
  })

  describe("locationPathname", () => {
    test(
      "returns pathname",
      t => {
        t->expect(UrlState_History.locationPathname())->Expect.toBe("/")
      },
    )

    test(
      "returns full pathname",
      t => {
        WebAPI.Global.history->WebAPI.History.replaceState(
          ~data=JSON.Encode.null,
          ~unused="",
          ~url="/some/path?foo=bar",
        )
        t->expect(UrlState_History.locationPathname())->Expect.toBe("/some/path")
      },
    )
  })

  describe("getParam", () => {
    test(
      "returns Some for existing param",
      t => {
        WebAPI.Global.history->WebAPI.History.replaceState(
          ~data=JSON.Encode.null,
          ~unused="",
          ~url="/?key=value",
        )
        t->expect(UrlState_History.getParam("key"))->Expect.toBe(Some("value"))
      },
    )

    test(
      "returns None for missing param",
      t => {
        t->expect(UrlState_History.getParam("nonexistent"))->Expect.toBe(None)
      },
    )

    test(
      "returns first value for repeated keys",
      t => {
        WebAPI.Global.history->WebAPI.History.replaceState(
          ~data=JSON.Encode.null,
          ~unused="",
          ~url="/?tag=a&tag=b&tag=c",
        )
        t->expect(UrlState_History.getParam("tag"))->Expect.toBe(Some("a"))
      },
    )
  })

  describe("getAllParams", () => {
    test(
      "returns empty array for missing param",
      t => {
        t->expect(UrlState_History.getAllParams("nonexistent"))->Expect.toEqual([])
      },
    )

    test(
      "returns all values for repeated keys",
      t => {
        WebAPI.Global.history->WebAPI.History.replaceState(
          ~data=JSON.Encode.null,
          ~unused="",
          ~url="/?tag=a&tag=b&tag=c",
        )
        t->expect(UrlState_History.getAllParams("tag"))->Expect.toEqual(["a", "b", "c"])
      },
    )

    test(
      "returns single value as array",
      t => {
        WebAPI.Global.history->WebAPI.History.replaceState(
          ~data=JSON.Encode.null,
          ~unused="",
          ~url="/?single=value",
        )
        t->expect(UrlState_History.getAllParams("single"))->Expect.toEqual(["value"])
      },
    )
  })

  describe("setSearchParams", () => {
    test(
      "sets params with Replace mode",
      t => {
        UrlState_History.setSearchParams(~mode=Replace, [("page", ["1"]), ("q", ["test"])])

        t->expect(UrlState_History.getParam("page"))->Expect.toBe(Some("1"))
        t->expect(UrlState_History.getParam("q"))->Expect.toBe(Some("test"))
      },
    )

    test(
      "sets repeated key params",
      t => {
        UrlState_History.setSearchParams(~mode=Replace, [("tag", ["a", "b", "c"])])

        t->expect(UrlState_History.getAllParams("tag"))->Expect.toEqual(["a", "b", "c"])
      },
    )

    test(
      "clears existing params when setting new ones",
      t => {
        // First set some params
        UrlState_History.setSearchParams(~mode=Replace, [("old", ["value"])])
        // Then set different params
        UrlState_History.setSearchParams(~mode=Replace, [("new", ["value"])])

        t->expect(UrlState_History.getParam("old"))->Expect.toBe(None)
        t->expect(UrlState_History.getParam("new"))->Expect.toBe(Some("value"))
      },
    )

    test(
      "preserves pathname when setting params",
      t => {
        WebAPI.Global.history->WebAPI.History.replaceState(
          ~data=JSON.Encode.null,
          ~unused="",
          ~url="/some/path",
        )

        UrlState_History.setSearchParams(~mode=Replace, [("key", ["value"])])

        t->expect(UrlState_History.locationPathname())->Expect.toBe("/some/path")
        t->expect(UrlState_History.getParam("key"))->Expect.toBe(Some("value"))
      },
    )

    test(
      "Push mode updates URL",
      t => {
        UrlState_History.setSearchParams(~mode=Push, [("page", ["2"])])
        t->expect(UrlState_History.getParam("page"))->Expect.toBe(Some("2"))
      },
    )
  })

  describe("subscribe", () => {
    testAsync(
      "calls callback on popstate event",
      async t => {
        let callCount = ref(0)
        let unsubscribe = UrlState_History.subscribe(() => {
          callCount := callCount.contents + 1
        })

        // Trigger popstate
        let event = WebAPI.Event.make(~type_="popstate")
        WebAPI.Global.dispatchEvent(event)->ignore

        // Wait a tick for event processing
        await Promise.resolve()

        t->expect(callCount.contents)->Expect.toBe(1)

        unsubscribe()
      },
    )

    testAsync(
      "unsubscribe stops callbacks",
      async t => {
        let callCount = ref(0)
        let unsubscribe = UrlState_History.subscribe(() => {
          callCount := callCount.contents + 1
        })

        unsubscribe()

        // Trigger popstate after unsubscribe
        let event = WebAPI.Event.make(~type_="popstate")
        WebAPI.Global.dispatchEvent(event)->ignore

        await Promise.resolve()

        t->expect(callCount.contents)->Expect.toBe(0)
      },
    )
  })

  describe("getParamsDict", () => {
    test(
      "returns empty dict when no params",
      t => {
        let dict = UrlState_History.getParamsDict()
        t->expect(dict->Dict.toArray->Array.length)->Expect.toBe(0)
      },
    )

    test(
      "returns dict with all params",
      t => {
        WebAPI.Global.history->WebAPI.History.replaceState(
          ~data=JSON.Encode.null,
          ~unused="",
          ~url="/?page=1&q=test&sort=date",
        )

        let dict = UrlState_History.getParamsDict()
        t->expect(dict->Dict.get("page"))->Expect.toBe(Some("1"))
        t->expect(dict->Dict.get("q"))->Expect.toBe(Some("test"))
        t->expect(dict->Dict.get("sort"))->Expect.toBe(Some("date"))
      },
    )

    test(
      "first value wins for repeated keys",
      t => {
        WebAPI.Global.history->WebAPI.History.replaceState(
          ~data=JSON.Encode.null,
          ~unused="",
          ~url="/?tag=first&tag=second",
        )

        let dict = UrlState_History.getParamsDict()
        t->expect(dict->Dict.get("tag"))->Expect.toBe(Some("first"))
      },
    )
  })

  describe("getAllParamsDict", () => {
    test(
      "returns empty dict when no params",
      t => {
        let dict = UrlState_History.getAllParamsDict()
        t->expect(dict->Dict.toArray->Array.length)->Expect.toBe(0)
      },
    )

    test(
      "returns arrays for all values",
      t => {
        WebAPI.Global.history->WebAPI.History.replaceState(
          ~data=JSON.Encode.null,
          ~unused="",
          ~url="/?page=1&tag=a&tag=b",
        )

        let dict = UrlState_History.getAllParamsDict()
        t->expect(dict->Dict.get("page"))->Expect.toEqual(Some(["1"]))
        t->expect(dict->Dict.get("tag"))->Expect.toEqual(Some(["a", "b"]))
      },
    )
  })
})
