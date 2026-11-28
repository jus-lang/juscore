type edit = { span : Loc.span; text : string }
type fix = { description : string; edits : edit list }
type related = { rspan : Loc.span; rmessage : string }

type t = {
  code : Code.t;
  message : string;
  span : Loc.span;
  expected : string option;
  found : string option;
  notes : string list;
  related : related list;
  fixes : fix list;
}
