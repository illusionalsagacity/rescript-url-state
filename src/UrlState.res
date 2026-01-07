// Re-export main types and modules
module Parser = UrlState_Parser
module Parsers = UrlState_Parsers
module Schema = UrlState_Schema
module History = UrlState_History

// Re-export simple hooks
let useQueryParam = UrlState_Hook.useQueryParam
let useQueryParamOpt = UrlState_Hook.useQueryParamOpt

// Re-export hook options type
type options = UrlState_Hook.options

// Re-export reducer types
type fieldDecoder = UrlState_Reducer.fieldDecoder
type fieldEncoder = UrlState_Reducer.fieldEncoder

// Re-export reducer functor
module MakeReducer = UrlState_Reducer.Make
module type ReducerConfig = UrlState_Reducer.Config

// Re-export update mode
type updateMode = UrlState_History.updateMode
let push = UrlState_History.Push
let replace = UrlState_History.Replace
