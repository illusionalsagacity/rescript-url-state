// First-class polymorphic accessors
// The accessor captures URL params internally
type fieldDecoder = {
  get: 'value 'tags. UrlState_Schema.field<'value, 'tags> => 'value,
}

type fieldEncoder = {
  set: 'value 'tags. (UrlState_Schema.field<'value, 'tags>, 'value) => array<(string, array<string>)>,
}

module type Config = {
  type state
  type action
  type schema

  let reducer: (state, action) => state
  let initial: state
  let schema: schema

  // User provides mapping functions using first-class polymorphic accessors
  let decode: (fieldDecoder, schema) => state
  let encode: (fieldEncoder, schema, state) => array<(string, array<string>)>

  let updateMode: UrlState_History.updateMode
}

module Make = (C: Config) => {
  // Create a decoder that reads from URL params
  let makeDecoder = (params: dict<string>): fieldDecoder => {
    get: (
      type value,
      field: UrlState_Schema.field<value, _>,
    ): value => {
      let key = field->UrlState_Schema.getKey
      let parser = field->UrlState_Schema.getParser
      let default = field->UrlState_Schema.getDefaultOpt

      switch params->Dict.get(key) {
      | Some(urlValue) =>
        switch parser.parse(urlValue) {
        | Some(parsed) => parsed
        | None =>
          switch default {
          | Some(d) => d
          | None => JsError.throwWithMessage(`Failed to parse field ${key}`)
          }
        }
      | None =>
        switch default {
        | Some(d) => d
        | None => JsError.throwWithMessage(`Missing required field ${key}`)
        }
      }
    },
  }

  // Create an encoder that serializes state to URL params
  let makeEncoder = (): fieldEncoder => {
    set: (
      type value,
      field: UrlState_Schema.field<value, _>,
      value: value,
    ): array<(string, array<string>)> => {
      let key = field->UrlState_Schema.getKey
      let parser = field->UrlState_Schema.getParser
      let serialized = parser.serialize(value)

      // For empty strings (like optional None), don't include in URL
      if serialized == "" {
        []
      } else {
        [(key, [serialized])]
      }
    },
  }

  let use = (): (C.state, C.action => unit) => {
    // Subscribe to URL changes
    let params = UrlState_Store.useSearchParams()

    // Decode current state from URL
    let state = React.useMemo1(() => {
      let decoder = makeDecoder(params)
      C.decode(decoder, C.schema)
    }, [params])

    // Ref to track current state for dispatch
    let stateRef = React.useRef(state)
    stateRef.current = state

    // Create dispatch function
    let dispatch = React.useCallback0((action: C.action) => {
      let currentState = stateRef.current
      let newState = C.reducer(currentState, action)

      // Encode new state to URL params
      let encoder = makeEncoder()
      let newParams = C.encode(encoder, C.schema, newState)

      UrlState_History.setSearchParams(~mode=C.updateMode, newParams)
    })

    // Push initial state to URL on mount (state wins)
    React.useEffect0(() => {
      let encoder = makeEncoder()
      let initialParams = C.encode(encoder, C.schema, C.initial)
      UrlState_History.setSearchParams(~mode=UrlState_History.Replace, initialParams)
      None
    })

    (state, dispatch)
  }
}
