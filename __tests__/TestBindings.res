// React Testing Library bindings
module RTL = {
  type renderResult

  @module("@testing-library/react")
  external render: React.element => renderResult = "render"

  @module("@testing-library/react")
  external cleanup: unit => unit = "cleanup"

  @module("@testing-library/react")
  external act: (unit => unit) => unit = "act"

  @module("@testing-library/react")
  external actAsync: (unit => promise<unit>) => promise<unit> = "act"

  // renderHook for testing hooks
  type hookResult<'a> = {current: 'a}
  type renderHookResult<'a> = {result: hookResult<'a>, rerender: unit => unit}

  @module("@testing-library/react")
  external renderHook: (unit => 'a) => renderHookResult<'a> = "renderHook"

  // Queries
  @send external getByText: (renderResult, string) => Dom.element = "getByText"
  @send external queryByText: (renderResult, string) => Nullable.t<Dom.element> = "queryByText"
  @send external getByTestId: (renderResult, string) => Dom.element = "getByTestId"
}

// jsdom window/location helpers
module JsdomHelpers = {
  // Reset URL to clean state
  let resetUrl = () => {
    WebAPI.Global.history->WebAPI.History.replaceState(
      ~data=JSON.Encode.null,
      ~unused="",
      ~url="/",
    )
  }

  // Set URL with specific search params
  let setUrl = (search: string) => {
    let url = "/" ++ (search != "" ? "?" ++ search : "")
    WebAPI.Global.history->WebAPI.History.replaceState(
      ~data=JSON.Encode.null,
      ~unused="",
      ~url,
    )
  }

  // Set URL with pathname and search
  let setFullUrl = (~pathname: string, ~search: string) => {
    let url = pathname ++ (search != "" ? "?" ++ search : "")
    WebAPI.Global.history->WebAPI.History.replaceState(
      ~data=JSON.Encode.null,
      ~unused="",
      ~url,
    )
  }

  // Dispatch popstate event to simulate browser navigation
  let dispatchPopstate = () => {
    let event = WebAPI.Event.make(~type_="popstate")
    WebAPI.Global.dispatchEvent(event)->ignore
  }
}
