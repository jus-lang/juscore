(** Accumulates the diagnostics of one run (architecture §5.5).

    A collector is the only mutable state allowed in the implementation
    (architecture §3; AGENTS.md, rule 5). It is created per run and passed
    explicitly; there is no global collector. *)

type c

val create : unit -> c
(** A new, empty collector, independent of every other collector. *)

val report : c -> Diagnostic.t -> unit
(** Adds a diagnostic. Duplicates are kept. *)

val to_list : c -> Diagnostic.t list
(** The diagnostics reported so far, sorted by file ([String.compare], byte
    order), start line, start column and code ([String.compare] on
    {!Code.to_string}). The sort is stable: diagnostics with the same key keep
    the order in which they were reported. Does not modify the collector:
    calling it again returns the same list, extended by later reports. *)
