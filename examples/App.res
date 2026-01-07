// URL Display component - shows current URL
module UrlDisplay = {
  @react.component
  let make = () => {
    // Subscribe to URL changes to trigger re-render
    let _ = UrlState_Store.useSearchParams()
    let search = UrlState_History.locationSearch()

    <div className="url-display">
      {React.string("URL: " ++ UrlState_History.locationPathname() ++ search)}
    </div>
  }
}

// Example 1: Simple Search Form using useQueryParam hooks
module SearchExample = {
  let searchField = UrlState_Schema.optional(~key="q", ~parser=UrlState_Parsers.string)
  let sortField = UrlState_Schema.required(
    ~key="sort",
    ~parser=UrlState_Parsers.stringLiteral(["relevance", "date", "name"]),
    ~default="relevance",
  )

  @react.component
  let make = () => {
    let (search, setSearch) = UrlState_Hook.useQueryParamOpt(searchField)
    let (sort, setSort) = UrlState_Hook.useQueryParam(sortField)

    let handleSearchChange = evt => {
      let value = ReactEvent.Form.target(evt)["value"]
      if value == "" {
        setSearch(None)
      } else {
        setSearch(Some(value))
      }
    }

    let handleSortChange = evt => {
      let value = ReactEvent.Form.target(evt)["value"]
      setSort(value)
    }

    <div className="example-section">
      <h2> {React.string("Search Form (useQueryParam hooks)")} </h2>
      <p>
        {React.string("Individual hooks for each field. Changes update the URL immediately.")}
      </p>
      <div className="form-group">
        <label> {React.string("Search Query")} </label>
        <input
          type_="text"
          value={search->Option.getOr("")}
          onChange={handleSearchChange}
          placeholder="Type to search..."
        />
      </div>
      <div className="form-group">
        <label> {React.string("Sort By")} </label>
        <select value={sort} onChange={handleSortChange}>
          <option value="relevance"> {React.string("Relevance")} </option>
          <option value="date"> {React.string("Date")} </option>
          <option value="name"> {React.string("Name")} </option>
        </select>
      </div>
      <div className="state-display">
        <pre>
          {React.string(
            `search: ${search->Option.mapOr("None", s => `Some("${s}")`)}
sort: "${sort}"`,
          )}
        </pre>
      </div>
    </div>
  }
}

// Example 2: Pagination using Reducer pattern
module PaginationConfig = {
  type state = {
    page: int,
    perPage: int,
  }

  type action =
    | NextPage
    | PrevPage
    | SetPage(int)
    | SetPerPage(int)
    | Reset

  let initial = {page: 1, perPage: 10}

  let reducer = (state, action) =>
    switch action {
    | NextPage => {...state, page: state.page + 1}
    | PrevPage => {...state, page: Math.Int.max(1, state.page - 1)}
    | SetPage(page) => {...state, page: Math.Int.max(1, page)}
    | SetPerPage(perPage) => {page: 1, perPage: perPage}
    | Reset => initial
    }

  type schema = {
    page: UrlState_Schema.required<int>,
    perPage: UrlState_Schema.required<int>,
  }

  let schema: schema = {
    page: UrlState_Schema.required(~key="page", ~parser=UrlState_Parsers.int, ~default=1),
    perPage: UrlState_Schema.required(~key="perPage", ~parser=UrlState_Parsers.int, ~default=10),
  }

  let decode = ({get}: UrlState_Reducer.fieldDecoder, schema: schema): state => {
    page: get(schema.page),
    perPage: get(schema.perPage),
  }

  let encode = ({set}: UrlState_Reducer.fieldEncoder, schema: schema, state: state) => {
    [set(schema.page, state.page), set(schema.perPage, state.perPage)]->Array.flat
  }

  let updateMode = UrlState_History.Replace
}

module PaginationReducer = UrlState_Reducer.Make(PaginationConfig)

module PaginationExample = {
  @react.component
  let make = () => {
    let (state, dispatch) = PaginationReducer.use()

    let handlePerPageChange = evt => {
      let value = ReactEvent.Form.target(evt)["value"]
      switch Int.fromString(value) {
      | Some(n) => dispatch(SetPerPage(n))
      | None => ()
      }
    }

    let handlePageInput = evt => {
      let value = ReactEvent.Form.target(evt)["value"]
      switch Int.fromString(value) {
      | Some(n) => dispatch(SetPage(n))
      | None => ()
      }
    }

    <div className="example-section">
      <h2> {React.string("Pagination (Reducer pattern)")} </h2>
      <p>
        {React.string(
          "Uses the UrlState_Reducer.Make functor for state management with actions.",
        )}
      </p>
      <div className="pagination">
        <button onClick={_ => dispatch(PrevPage)} disabled={state.page <= 1}>
          {React.string("<< Prev")}
        </button>
        <span> {React.string(`Page ${Int.toString(state.page)}`)} </span>
        <button onClick={_ => dispatch(NextPage)}> {React.string("Next >>")} </button>
      </div>
      <div className="form-group" style={{marginTop: "15px"}}>
        <label> {React.string("Go to Page")} </label>
        <input
          type_="number"
          value={Int.toString(state.page)}
          onChange={handlePageInput}
          min="1"
          style={{width: "100px"}}
        />
      </div>
      <div className="form-group">
        <label> {React.string("Items Per Page")} </label>
        <select value={Int.toString(state.perPage)} onChange={handlePerPageChange}>
          <option value="5"> {React.string("5")} </option>
          <option value="10"> {React.string("10")} </option>
          <option value="25"> {React.string("25")} </option>
          <option value="50"> {React.string("50")} </option>
        </select>
      </div>
      <button className="secondary" onClick={_ => dispatch(Reset)}>
        {React.string("Reset to Defaults")}
      </button>
      <div className="state-display">
        <pre>
          {React.string(`{
  page: ${Int.toString(state.page)},
  perPage: ${Int.toString(state.perPage)}
}`)}
        </pre>
      </div>
    </div>
  }
}

// Example 3: Tags/Array values
module TagsExample = {
  let tagsField = UrlState_Schema.required(
    ~key="tags",
    ~parser=UrlState_Parsers.arrayWithSeparator(UrlState_Parsers.string, ~separator=","),
    ~default=[],
  )

  @react.component
  let make = () => {
    let (tags, setTags) = UrlState_Hook.useQueryParam(tagsField)
    let (inputValue, setInputValue) = React.useState(() => "")

    let addTag = () => {
      let trimmed = inputValue->String.trim
      if trimmed != "" && !(tags->Array.includes(trimmed)) {
        setTags(Array.concat(tags, [trimmed]))
        setInputValue(_ => "")
      }
    }

    let removeTag = tag => {
      setTags(tags->Array.filter(t => t != tag))
    }

    let handleKeyDown = evt => {
      if ReactEvent.Keyboard.key(evt) == "Enter" {
        ReactEvent.Keyboard.preventDefault(evt)
        addTag()
      }
    }

    <div className="example-section">
      <h2> {React.string("Tags (Array values)")} </h2>
      <p>
        {React.string("Demonstrates array serialization with comma separator.")}
      </p>
      <div className="form-group">
        <label> {React.string("Add Tags")} </label>
        <div style={{display: "flex", gap: "10px"}}>
          <input
            type_="text"
            value={inputValue}
            onChange={evt => setInputValue(_ => ReactEvent.Form.target(evt)["value"])}
            onKeyDown={handleKeyDown}
            placeholder="Type and press Enter..."
            style={{flex: "1"}}
          />
          <button onClick={_ => addTag()}> {React.string("Add")} </button>
        </div>
      </div>
      <div style={{marginBottom: "15px"}}>
        {if Array.length(tags) == 0 {
          <span style={{color: "#999"}}>
            {React.string("No tags added")}
          </span>
        } else {
          tags
          ->Array.mapWithIndex((tag, i) =>
            <span key={Int.toString(i)} className="tag">
              {React.string(tag)}
              <button onClick={_ => removeTag(tag)}> {React.string("x")} </button>
            </span>
          )
          ->React.array
        }}
      </div>
      <button className="secondary" onClick={_ => setTags([])}>
        {React.string("Clear All")}
      </button>
      <div className="state-display">
        <pre>
          {React.string(
            `tags: [${tags->Array.map(t => `"${t}"`)->Array.join(", ")}]`,
          )}
        </pre>
      </div>
    </div>
  }
}

// Example 4: Boolean toggle
module ToggleExample = {
  let showAdvancedField = UrlState_Schema.required(
    ~key="advanced",
    ~parser=UrlState_Parsers.bool,
    ~default=false,
  )
  let debugField = UrlState_Schema.required(
    ~key="debug",
    ~parser=UrlState_Parsers.bool,
    ~default=false,
  )

  @react.component
  let make = () => {
    let (showAdvanced, setShowAdvanced) = UrlState_Hook.useQueryParam(showAdvancedField)
    let (debug, setDebug) = UrlState_Hook.useQueryParam(debugField)

    <div className="example-section">
      <h2> {React.string("Boolean Toggles")} </h2>
      <p> {React.string("Checkbox state persisted in URL.")} </p>
      <div className="form-group">
        <label style={{display: "flex", alignItems: "center", gap: "8px"}}>
          <input
            type_="checkbox"
            checked={showAdvanced}
            onChange={_ => setShowAdvanced(!showAdvanced)}
          />
          {React.string("Show Advanced Options")}
        </label>
      </div>
      <div className="form-group">
        <label style={{display: "flex", alignItems: "center", gap: "8px"}}>
          <input type_="checkbox" checked={debug} onChange={_ => setDebug(!debug)} />
          {React.string("Enable Debug Mode")}
        </label>
      </div>
      {if showAdvanced {
        <div
          style={{
            background: "#fff3cd",
            padding: "15px",
            borderRadius: "4px",
            marginTop: "10px",
          }}>
          {React.string("Advanced options would appear here...")}
        </div>
      } else {
        React.null
      }}
      {if debug {
        <div
          style={{
            background: "#d4edda",
            padding: "15px",
            borderRadius: "4px",
            marginTop: "10px",
          }}>
          {React.string("Debug mode is ON")}
        </div>
      } else {
        React.null
      }}
      <div className="state-display">
        <pre>
          {React.string(`showAdvanced: ${showAdvanced ? "true" : "false"}
debug: ${debug ? "true" : "false"}`)}
        </pre>
      </div>
    </div>
  }
}

// Main App
@react.component
let make = () => {
  <div>
    <h1> {React.string("rescript-url-state Examples")} </h1>
    <p>
      {React.string(
        "This demo showcases URL state management. All form values are synced to the URL. " ++
        "Try changing values and notice the URL updates. Refresh the page to see state restored from URL.",
      )}
    </p>
    <UrlDisplay />
    <SearchExample />
    <PaginationExample />
    <TagsExample />
    <ToggleExample />
  </div>
}
