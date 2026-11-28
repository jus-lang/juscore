(** Source locations (architecture §5.1; language definition §10.1).

    Lines and columns start at 1. Columns count bytes of the UTF-8 source, not
    characters. A span covers the bytes from [start] (inclusive) to [stop]
    (exclusive). File names are kept exactly as received: they are never
    normalized, resolved or made relative. *)

type pos = { line : int; col : int }

type span = { file : string; start : pos; stop : pos }
(** Precondition for every span: [start <= stop] in (line, column) order. *)

val merge : span -> span -> span
(** [merge a b] is the smallest span containing both [a] and [b]: it starts at
    the earlier of the two starts and stops at the later of the two stops,
    comparing positions by line and then by column. It is commutative,
    associative and idempotent.

    @raise Invalid_argument
      ["Loc.merge"] if [a.file] and [b.file] differ (compared as strings,
      without any normalization). *)
