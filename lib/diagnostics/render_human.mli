(** The [human] renderer, minimal version (DT-016; DOI-13), until milestone M5
    adds the full format of the language definition §11.4 (source excerpt,
    notes, help).

    Each diagnostic, in the order received, becomes two lines: the first two
    lines of the §11.4 format,
    {v
    <severity>[<code>]: <message>
      --> <file>:<line>:<col>
    v}
    where [<line>:<col>] is the start of the span and [<file>] is printed
    exactly as received. Blocks are not separated by blank lines. An empty list
    renders as the empty string. The source text is not used.

    This is not an experimental treatment: the variant D1 will have its own
    renderer in M5. Its exact output is nevertheless frozen in tests. *)

val render : sources:(string -> string option) -> Diagnostic.t list -> string
