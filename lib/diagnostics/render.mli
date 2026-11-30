(** The renderers (architecture §5.5; DT-016). There is no dynamic registration:
    the list is an immutable value, so there is no global mutable state
    (architecture §3). *)

type renderer = {
  name : string;
  render : sources:(string -> string option) -> Diagnostic.t list -> string;
}
(** [render ~sources diagnostics] formats diagnostics already sorted by the
    collector. [sources] maps a file name to its text, for renderers that show
    source excerpts. Records contain a function: compare them by [name]. *)

val all : renderer list
(** Every renderer, with unique names, in a fixed order. In M0: [human], then
    [json]. The experimental variants are added in M5. *)

val find : string -> renderer option
(** [find name] is the renderer whose name is exactly [name] (case-sensitive, no
    trimming, no prefix matching), if any. *)
