(** Parser of JusCore (architecture §5.3; language definition §4).

    Both entry points stop at the first lexical or syntax error and return
    [Error] with exactly one diagnostic (DT-052, I8 (i)). They never raise an
    exception. The error reported is the first one detected reading from left to
    right: the tokens come from {!Lexer.tokenize}, and a lexical error is
    reported only when the parser asks for the token after the last one read
    before it, so that an earlier syntax error is reported first (DT-073,
    DT-081).

    {b Spans} (architecture §5.1). A node spans from the first byte of its first
    token to the end of its last token. A parenthesized expression has no node
    of its own: the inner node's span includes the parentheses. A declaration
    spans from its keyword to the end of its last token; a [requires] or
    [ensures] clause, from its keyword to the end of its condition; a match arm,
    from its [|] to the end of its body. The header of a [match] spans from
    [match] to the end of [with] (DT-076). An error at the end of the input has
    a zero-width span at the final position.

    {b Diagnostics.}
    - E001 to E005: lexical errors, as reported by {!Lexer.tokenize}.
    - E101, unexpected token: [unexpected <found>; expected one of: <expected>].
      The found token is shown by its spelling between single quotes for a token
      without a value (['then']), by its source text between single quotes for
      the others (['Nat'], ['5tz']), and as [end of file] (or
      [end of expression] for {!parse_expr}) at the end of the input. The
      expected tokens are those the parser accepts at that point (DT-073): the
      whole set of tokens that start an expression is shown as [expression], and
      the whole set that starts a pattern as [pattern] (DT-076); a token without
      a value appears by its spelling between single quotes; the others by their
      class: [uppercase identifier], [lowercase identifier], [number],
      [tez literal], [string literal], [address literal]; the end of the input
      as [end of file], or [end of expression] for {!parse_expr} (DT-088). No
      repetition, in the alphabetical order of the text shown.
    - E101 on the [)] of an uppercase identifier followed by empty parentheses
      ([Claimed()], [Some()], [| A()] in an [inductive]), with one fix,
      ["remove the empty parentheses"], whose only edit replaces the text from
      the [(] to the [)], inclusive, by nothing (Q-M1-01, DT-079).
    - E102 and E103 (JC-M1-006b):
      ['match' starting here is not closed with 'end'] (also ['structure'] and
      ['inductive']), and
      [a file must start with exactly one 'contract' header].

    The texts of the messages are provisional: they are part of the stimulus of
    the experimental protocol, and are frozen only with the approval of the
    protocol's owners. *)

val parse_program :
  file:string -> string -> (Ast.program, Diagnostic.t list) result
(** [parse_program ~file source] parses a whole contract. [file] is used only in
    the spans. *)

val parse_expr :
  source:string ->
  after:Lexing.position ->
  Lexer.located list ->
  (Ast.expr, Diagnostic.t list) result
(** [parse_expr ~source ~after tokens] parses one expression of a scenario file
    (architecture §8.2; DT-051): [tokens] is a slice of the result of
    {!Lexer.tokenize} on [source], without [EOF] and without lexical errors. The
    slice ends at a synthetic end of zero width just after its last token, or at
    [after] if it is empty; [after] is the position just after the token that
    precedes the slice. The spans are those of the tokens, in the scenario file.
*)
