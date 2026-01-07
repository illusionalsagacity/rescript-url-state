type t<'a> = {
  parse: string => option<'a>,
  serialize: 'a => string,
  eq: ('a, 'a) => bool,
}

let make = (~parse, ~serialize, ~eq=(a, b) => a == b) => {
  parse,
  serialize,
  eq,
}

let map = (parser, f, g) => {
  parse: s => parser.parse(s)->Option.map(f),
  serialize: v => parser.serialize(g(v)),
  eq: (a, b) => parser.eq(g(a), g(b)),
}

let contramap = (parser, f) => {
  parse: s => parser.parse(f(s)),
  serialize: parser.serialize,
  eq: parser.eq,
}
