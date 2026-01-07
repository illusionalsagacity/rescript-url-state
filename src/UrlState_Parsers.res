let string: UrlState_Parser.t<string> = {
  parse: s => Some(s),
  serialize: s => s,
  eq: (a, b) => a == b,
}

let int: UrlState_Parser.t<int> = {
  parse: s =>
    switch Int.fromString(s) {
    | Some(i) if Int.toString(i) == s => Some(i)
    | _ => None
    },
  serialize: i => Int.toString(i),
  eq: (a, b) => a == b,
}

let float: UrlState_Parser.t<float> = {
  parse: s => Float.fromString(s),
  serialize: f => Float.toString(f),
  eq: (a, b) => a == b,
}

let bool: UrlState_Parser.t<bool> = {
  parse: s =>
    switch s {
    | "true" | "1" => Some(true)
    | "false" | "0" => Some(false)
    | _ => None
    },
  serialize: b => b ? "true" : "false",
  eq: (a, b) => a == b,
}

let date: UrlState_Parser.t<Date.t> = {
  parse: s => {
    let d = Date.fromString(s)
    if Float.isNaN(d->Date.getTime) {
      None
    } else {
      Some(d)
    }
  },
  serialize: d => d->Date.toISOString,
  eq: (a, b) => a->Date.getTime == b->Date.getTime,
}

let isoDate: UrlState_Parser.t<Date.t> = {
  parse: s => {
    // Parse ISO date format (YYYY-MM-DD)
    let d = Date.fromString(s ++ "T00:00:00.000Z")
    if Float.isNaN(d->Date.getTime) {
      None
    } else {
      Some(d)
    }
  },
  serialize: d => d->Date.toISOString->String.slice(~start=0, ~end=10),
  eq: (a, b) => a->Date.getTime == b->Date.getTime,
}

let json = (decode: JSON.t => option<'a>, encode: 'a => JSON.t): UrlState_Parser.t<'a> => {
  parse: s => {
    try {
      s->JSON.parseOrThrow->decode
    } catch {
    | _ => None
    }
  },
  serialize: v => v->encode->JSON.stringify,
  eq: (a, b) => a->encode->JSON.stringify == b->encode->JSON.stringify,
}

let stringLiteral = (literals: array<string>): UrlState_Parser.t<string> => {
  parse: s =>
    if literals->Array.includes(s) {
      Some(s)
    } else {
      None
    },
  serialize: s => s,
  eq: (a, b) => a == b,
}

// Array element parser type - wraps a parser for use with arrays
type arrayElementParser<'a> = {parser: UrlState_Parser.t<'a>}

let arrayOf = (elementParser: UrlState_Parser.t<'a>): arrayElementParser<'a> => {
  parser: elementParser,
}

// Helper for parsing arrays with a separator (comma by default)
let arrayWithSeparator = (
  elementParser: UrlState_Parser.t<'a>,
  ~separator: string=",",
): UrlState_Parser.t<array<'a>> => {
  parse: s => {
    if s == "" {
      Some([])
    } else {
      let parts = s->String.split(separator)
      let results = parts->Array.filterMap(part => elementParser.parse(part))
      if results->Array.length == parts->Array.length {
        Some(results)
      } else {
        None
      }
    }
  },
  serialize: arr =>
    arr->Array.map(v => elementParser.serialize(v))->Array.join(separator),
  eq: (a, b) => {
    if a->Array.length != b->Array.length {
      false
    } else {
      a->Array.everyWithIndex((v, i) =>
        switch b->Array.get(i) {
        | Some(bv) => elementParser.eq(v, bv)
        | None => false
        }
      )
    }
  },
}
