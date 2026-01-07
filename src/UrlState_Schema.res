// Phantom type tags for field optionality
module Tags = {
  type r = [#required]
  type o = [#optional]
  type all = [r | o]
}

// Internal representation of a field
type fieldInternal<'value> = {
  key: string,
  parser: UrlState_Parser.t<'value>,
  default: option<'value>,
}

// Field type with phantom parameter for optionality constraint
type field<'value, 'tags> = fieldInternal<'value> constraint 'tags = [< Tags.all]

// Constrained type aliases for ergonomics - using closed types for type aliases
type required<'value> = field<'value, [#required]>
type optional<'value> = field<option<'value>, [#optional]>

// Field constructors
let required = (~key: string, ~parser: UrlState_Parser.t<'a>, ~default: 'a): required<'a> => {
  key,
  parser,
  default: Some(default),
}

let optional = (~key: string, ~parser: UrlState_Parser.t<'a>): optional<'a> => {
  key,
  parser: {
    parse: s => Some(parser.parse(s)),
    serialize: v =>
      switch v {
      | Some(val) => parser.serialize(val)
      | None => ""
      },
    eq: (a, b) =>
      switch (a, b) {
      | (Some(va), Some(vb)) => parser.eq(va, vb)
      | (None, None) => true
      | _ => false
      },
  },
  default: Some(None),
}

// For array fields with native repeated keys format
let requiredArray = (
  ~key: string,
  ~elementParser: UrlState_Parsers.arrayElementParser<'a>,
  ~default: array<'a>,
): required<array<'a>> => {
  key,
  parser: {
    parse: _ => Some([]), // Parsing is handled specially by the store for arrays
    serialize: arr =>
      arr->Array.map(v => elementParser.parser.serialize(v))->Array.join(","),
    eq: (a, b) => {
      if a->Array.length != b->Array.length {
        false
      } else {
        a->Array.everyWithIndex((v, i) =>
          switch b->Array.get(i) {
          | Some(bv) => elementParser.parser.eq(v, bv)
          | None => false
          }
        )
      }
    },
  },
  default: Some(default),
}

// Runtime field access (internal)
let getKey = (f: field<'value, _>): string => f.key

let getParser = (f: field<'value, _>): UrlState_Parser.t<'value> => f.parser

let getDefault = (f: required<'value>): 'value => {
  switch f.default {
  | Some(d) => d
  | None => JsError.throwWithMessage("Required field must have a default")
  }
}

let getDefaultOpt = (f: field<'value, _>): option<'value> => f.default
