open Vitest

// Helper to reset URL and cache
let resetState = () => {
  WebAPI.Global.history->WebAPI.History.replaceState(
    ~data=JSON.Encode.null,
    ~unused="",
    ~url="/",
  )
  UrlState_Store.resetCacheForTesting()
}

describe("UrlState_Store", () => {
  beforeEach(() => {
    resetState()
  })

  describe("getSnapshot", () => {
    test(
      "returns empty dict when no params",
      t => {
        let dict = UrlState_Store.getSnapshot()
        t->expect(dict->Dict.toArray->Array.length)->Expect.toBe(0)
      },
    )

    test(
      "returns current params as dict",
      t => {
        WebAPI.Global.history->WebAPI.History.replaceState(
          ~data=JSON.Encode.null,
          ~unused="",
          ~url="/?page=1&q=test",
        )
        UrlState_Store.resetCacheForTesting()

        let dict = UrlState_Store.getSnapshot()
        t->expect(dict->Dict.get("page"))->Expect.toBe(Some("1"))
        t->expect(dict->Dict.get("q"))->Expect.toBe(Some("test"))
      },
    )

    test(
      "caches result for same URL",
      t => {
        WebAPI.Global.history->WebAPI.History.replaceState(
          ~data=JSON.Encode.null,
          ~unused="",
          ~url="/?key=value",
        )
        UrlState_Store.resetCacheForTesting()

        let dict1 = UrlState_Store.getSnapshot()
        let dict2 = UrlState_Store.getSnapshot()

        // Same reference due to caching
        t->expect(dict1 === dict2)->Expect.toBe(true)
      },
    )

    test(
      "invalidates cache when URL changes",
      t => {
        WebAPI.Global.history->WebAPI.History.replaceState(
          ~data=JSON.Encode.null,
          ~unused="",
          ~url="/?key=value1",
        )
        UrlState_Store.resetCacheForTesting()

        let dict1 = UrlState_Store.getSnapshot()

        WebAPI.Global.history->WebAPI.History.replaceState(
          ~data=JSON.Encode.null,
          ~unused="",
          ~url="/?key=value2",
        )

        let dict2 = UrlState_Store.getSnapshot()

        // Different reference after URL change
        t->expect(dict1 === dict2)->Expect.toBe(false)
        t->expect(dict2->Dict.get("key"))->Expect.toBe(Some("value2"))
      },
    )
  })

  describe("getAllSnapshot", () => {
    test(
      "returns arrays for all values",
      t => {
        WebAPI.Global.history->WebAPI.History.replaceState(
          ~data=JSON.Encode.null,
          ~unused="",
          ~url="/?tag=a&tag=b&single=x",
        )
        UrlState_Store.resetCacheForTesting()

        let dict = UrlState_Store.getAllSnapshot()
        t->expect(dict->Dict.get("tag"))->Expect.toEqual(Some(["a", "b"]))
        t->expect(dict->Dict.get("single"))->Expect.toEqual(Some(["x"]))
      },
    )

    test(
      "caches result for same URL",
      t => {
        WebAPI.Global.history->WebAPI.History.replaceState(
          ~data=JSON.Encode.null,
          ~unused="",
          ~url="/?key=value",
        )
        UrlState_Store.resetCacheForTesting()

        let dict1 = UrlState_Store.getAllSnapshot()
        let dict2 = UrlState_Store.getAllSnapshot()

        t->expect(dict1 === dict2)->Expect.toBe(true)
      },
    )
  })

  describe("subscribe", () => {
    testAsync(
      "registers callback for popstate",
      async t => {
        let called = ref(false)
        UrlState_Store.subscribe(
          () => {
            called := true
          },
          (),
        )

        let event = WebAPI.Event.make(~type_="popstate")
        WebAPI.Global.dispatchEvent(event)->ignore

        await Promise.resolve()

        t->expect(called.contents)->Expect.toBe(true)
      },
    )

    testAsync(
      "allows multiple subscriptions",
      async t => {
        let count1 = ref(0)
        let count2 = ref(0)

        // First subscription
        UrlState_Store.subscribe(
          () => {
            count1 := count1.contents + 1
          },
          (),
        )

        // Second subscription (both stay active)
        UrlState_Store.subscribe(
          () => {
            count2 := count2.contents + 1
          },
          (),
        )

        let event = WebAPI.Event.make(~type_="popstate")
        WebAPI.Global.dispatchEvent(event)->ignore

        await Promise.resolve()

        // Both callbacks should be called
        t->expect(count1.contents)->Expect.toBe(1)
        t->expect(count2.contents)->Expect.toBe(1)
      },
    )
  })

  describe("getServerSnapshot", () => {
    test(
      "returns empty dict for SSR",
      t => {
        let dict = UrlState_Store.getServerSnapshot()
        t->expect(dict->Dict.toArray->Array.length)->Expect.toBe(0)
      },
    )
  })

  describe("getServerAllSnapshot", () => {
    test(
      "returns empty dict for SSR",
      t => {
        let dict = UrlState_Store.getServerAllSnapshot()
        t->expect(dict->Dict.toArray->Array.length)->Expect.toBe(0)
      },
    )
  })

  describe("resetCacheForTesting", () => {
    test(
      "clears all cached values",
      t => {
        // Populate cache
        WebAPI.Global.history->WebAPI.History.replaceState(
          ~data=JSON.Encode.null,
          ~unused="",
          ~url="/?key=cached",
        )
        let _ = UrlState_Store.getSnapshot()

        // Reset
        UrlState_Store.resetCacheForTesting()

        // Change URL
        WebAPI.Global.history->WebAPI.History.replaceState(
          ~data=JSON.Encode.null,
          ~unused="",
          ~url="/?key=new",
        )

        // Should get new value, not cached
        let dict = UrlState_Store.getSnapshot()
        t->expect(dict->Dict.get("key"))->Expect.toBe(Some("new"))
      },
    )
  })
})
