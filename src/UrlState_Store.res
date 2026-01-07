// Cache for the current URL params to enable memoization
let cachedSearch = ref("")
let cachedParams: ref<option<dict<string>>> = ref(None)
let cachedAllParams: ref<option<dict<array<string>>>> = ref(None)

let getSnapshot = (): dict<string> => {
  let currentSearch = UrlState_History.locationSearch()
  if currentSearch != cachedSearch.contents {
    cachedSearch := currentSearch
    cachedParams := None
    cachedAllParams := None
  }

  switch cachedParams.contents {
  | Some(params) => params
  | None =>
    let params = UrlState_History.getParamsDict()
    cachedParams := Some(params)
    params
  }
}

let getAllSnapshot = (): dict<array<string>> => {
  let currentSearch = UrlState_History.locationSearch()
  if currentSearch != cachedSearch.contents {
    cachedSearch := currentSearch
    cachedParams := None
    cachedAllParams := None
  }

  switch cachedAllParams.contents {
  | Some(params) => params
  | None =>
    let params = UrlState_History.getAllParamsDict()
    cachedAllParams := Some(params)
    params
  }
}

// Subscribe function for useSyncExternalStore
// The binding expects (callback, unit) => unit signature
let subscribe = (callback: unit => unit, _: unit): unit => {
  UrlState_History.subscribe(callback)->ignore
}

// Hook to subscribe to URL search params changes
let useSearchParams = (): dict<string> => {
  SyncExternalStore.use(~subscribe, ~getSnapshot, ())
}

// Hook to subscribe to URL search params with array support
let useAllSearchParams = (): dict<array<string>> => {
  SyncExternalStore.use(~subscribe, ~getSnapshot=getAllSnapshot, ())
}

// Server snapshot for SSR (returns empty dict)
let getServerSnapshot = (): dict<string> => Dict.make()
let getServerAllSnapshot = (): dict<array<string>> => Dict.make()

// Reset cache for testing - allows proper test isolation
let resetCacheForTesting = () => {
  cachedSearch := ""
  cachedParams := None
  cachedAllParams := None
}
