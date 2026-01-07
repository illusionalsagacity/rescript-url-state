type options = {mode: UrlState_History.updateMode}

let defaultOptions: options = {mode: Replace}

// Internal hook for a single field
let useField = (
  field: UrlState_Schema.field<'value, _>,
  ~options: option<options>=?,
): ('value, 'value => unit) => {
  let opts = options->Option.getOr(defaultOptions)
  let key = field->UrlState_Schema.getKey
  let parser = field->UrlState_Schema.getParser
  let defaultValue = field->UrlState_Schema.getDefaultOpt

  // Subscribe to URL changes
  let params = UrlState_Store.useSearchParams()

  // Get current value from URL or use default
  let value = React.useMemo2(() => {
    switch params->Dict.get(key) {
    | Some(urlValue) =>
      switch parser.parse(urlValue) {
      | Some(parsed) => parsed
      | None => defaultValue->Option.getOrThrow
      }
    | None => defaultValue->Option.getOrThrow
    }
  }, (params, key))

  // Create setter that updates URL
  let setValue = React.useCallback3((newValue: 'value) => {
    let currentParams = UrlState_History.getAllParamsDict()
    let serialized = parser.serialize(newValue)

    // Build new params array
    let newParams =
      currentParams
      ->Dict.toArray
      ->Array.map(((k, values)) => {
        if k == key {
          (k, [serialized])
        } else {
          (k, values)
        }
      })

    // Add key if it wasn't in current params
    let hasKey = currentParams->Dict.get(key)->Option.isSome
    let finalParams = if hasKey {
      newParams
    } else {
      newParams->Array.concat([(key, [serialized])])
    }

    UrlState_History.setSearchParams(~mode=opts.mode, finalParams)
  }, (key, parser, opts.mode))

  // Push initial state to URL on mount if not present (state wins)
  React.useEffect2(() => {
    let currentParams = UrlState_History.getParamsDict()
    switch currentParams->Dict.get(key) {
    | Some(_) => ()
    | None =>
      // URL doesn't have this param, push default
      switch defaultValue {
      | Some(default) =>
        let serialized = parser.serialize(default)
        // Don't push empty values (e.g. None for optional fields)
        if serialized != "" {
          let allParams = UrlState_History.getAllParamsDict()
          let newParams = allParams->Dict.toArray->Array.concat([(key, [serialized])])
          UrlState_History.setSearchParams(~mode=Replace, newParams)
        }
      | None => ()
      }
    }
    None
  }, (key, defaultValue))

  (value, setValue)
}

// For required fields - constraint enforces [> Tags.r]
let useQueryParam = (
  field: UrlState_Schema.field<'value, [> UrlState_Schema.Tags.r]>,
  ~options: option<options>=?,
): ('value, 'value => unit) => {
  useField(field, ~options?)
}

// For optional fields - constraint enforces [> Tags.o]
let useQueryParamOpt = (
  field: UrlState_Schema.field<'value, [> UrlState_Schema.Tags.o]>,
  ~options: option<options>=?,
): ('value, 'value => unit) => {
  useField(field, ~options?)
}
