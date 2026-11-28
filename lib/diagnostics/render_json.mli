(** The basic [json] renderer (language definition §10.2 and §10.5; architecture
    §5.5).

    The output is one JSON list with one object per diagnostic, in the order
    received (the collector sorts; the renderer never reorders), compact and
    followed by a single newline. An empty list renders as ["[]\n"].

    Object keys, in this order: [code], [severity], [message], [span],
    [expected], [found], [notes], [related], [fixes]. Absent options and empty
    lists are omitted. A span is [{file, start, end}] with positions
    [{line, col}]; the span of an edit omits [file] when it is the file of the
    diagnostic. File names are printed exactly as received.

    This is not the experimental variant D3j: there is no [explanation] and no
    source excerpt. Its conventions are, however, the basis of D3j, so its exact
    bytes are experimental stimulus. The source text is not used. Strings are
    assumed to be valid UTF-8 and are not validated. *)

val render : sources:(string -> string option) -> Diagnostic.t list -> string
