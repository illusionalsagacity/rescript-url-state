type updateMode = Push | Replace

// Track all subscribed callbacks for manual notification
let subscribers: ref<array<unit => unit>> = ref([])

let notifySubscribers = () => {
  subscribers.contents->Array.forEach(callback => callback())
}

let locationSearch = () => WebAPI.Global.location.search
let locationPathname = () => WebAPI.Global.location.pathname

let getSearchParams = () => WebAPI.URLSearchParams.fromString(locationSearch())

let getParam = (key: string): option<string> => {
  getSearchParams()->WebAPI.URLSearchParams.get(key)->Null.toOption
}

let getAllParams = (key: string): array<string> => {
  getSearchParams()->WebAPI.URLSearchParams.getAll(key)
}

let setSearchParams = (~mode: updateMode, params: array<(string, array<string>)>) => {
  let searchParams = WebAPI.URLSearchParams.make()

  params->Array.forEach(((key, values)) => {
    values->Array.forEach(value => {
      searchParams->WebAPI.URLSearchParams.append(~name=key, ~value)
    })
  })

  let search = searchParams->WebAPI.URLSearchParams.toString
  let pathname = locationPathname()
  let url = search == "" ? pathname : pathname ++ "?" ++ search

  switch mode {
  | Push =>
    WebAPI.Global.history->WebAPI.History.pushState(~data=JSON.Encode.null, ~unused="", ~url)
  | Replace =>
    WebAPI.Global.history->WebAPI.History.replaceState(~data=JSON.Encode.null, ~unused="", ~url)
  }

  // Notify subscribers since pushState/replaceState don't trigger popstate
  notifySubscribers()
}

let subscribe = (callback: unit => unit): (unit => unit) => {
  // Add to subscribers for manual notifications
  subscribers := subscribers.contents->Array.concat([callback])

  // Also listen to popstate for browser back/forward
  let listener = _ => callback()
  WebAPI.Global.addEventListener(Custom("popstate"), listener)

  // Return unsubscribe that removes from both
  () => {
    subscribers := subscribers.contents->Array.filter(cb => cb !== callback)
    WebAPI.Global.removeEventListener(Custom("popstate"), listener)
  }
}

// Helper to get all params as a dict (for single values - first value wins)
let getParamsDict = (): dict<string> => {
  let params = getSearchParams()
  let result = Dict.make()
  let keysIter = params->WebAPI.URLSearchParams.keys

  let rec loop = () => {
    let next = keysIter->Iterator.next
    if next.done {
      ()
    } else {
      switch next.value {
      | Some(key) =>
        switch params->WebAPI.URLSearchParams.get(key)->Null.toOption {
        | Some(value) => result->Dict.set(key, value)
        | None => ()
        }
        loop()
      | None => ()
      }
    }
  }
  loop()
  result
}

// Helper to get all params with repeated keys (for arrays)
let getAllParamsDict = (): dict<array<string>> => {
  let params = getSearchParams()
  let result: dict<array<string>> = Dict.make()
  let keysIter = params->WebAPI.URLSearchParams.keys
  let seenKeys: dict<bool> = Dict.make()

  let rec loop = () => {
    let next = keysIter->Iterator.next
    if next.done {
      ()
    } else {
      switch next.value {
      | Some(key) =>
        if !(seenKeys->Dict.get(key)->Option.getOr(false)) {
          seenKeys->Dict.set(key, true)
          result->Dict.set(key, params->WebAPI.URLSearchParams.getAll(key))
        }
        loop()
      | None => ()
      }
    }
  }
  loop()
  result
}
