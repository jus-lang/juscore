(** The internal diagnostic record (architecture §5.5; language definition
    §10.1). Every output format is derived from this record only: renderers
    neither consult the AST nor recompute anything.

    The severity is not stored: it is [Code.severity d.code].

    Invariants not enforced by the types (documented here, not checked at run
    time):
    - [message] is a short English sentence, never empty;
    - every span satisfies [start <= stop] (see {!Loc.span}).

    Note: the label [span] exists both in {!edit} and in {!t}. When a record
    literal could be read as either type, annotate it, for example
    [({ span; text } : Diagnostic.edit)]. *)

type edit = { span : Loc.span; text : string }
(** Replace the bytes covered by [span] with [text]. The span is usually in the
    diagnostic's own file, but it may be in another one (for example, a scenario
    and its contract); renderers then show that file explicitly. *)

type fix = { description : string; edits : edit list }
(** A suggested correction: a description and the exact edits, in order. *)

type related = { rspan : Loc.span; rmessage : string }
(** Another location relevant to the diagnostic, with its own message. *)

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
(** [expected] and [found] are types printed in JusCore syntax, when the
    diagnostic involves them. The lists keep the order in which their elements
    were produced. *)
