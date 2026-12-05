(** Lexer of JusCore (architecture §5.2; language definition §3).

    The lexer works on the bytes of the source. It reads the source up to the
    end or up to the first lexical error (E001 to E005). It has no modes: the
    scenario parser (milestone M4) reuses the same tokens (DT-051).

    Positions follow definition §10.1: lines and columns start at 1, and columns
    count bytes. A [\r\n] counts as one line break. A UTF-8 byte order mark at
    the very start of the file is skipped and does not count in the columns of
    line 1 (D-JUS-2026-11-29a).

    When one lexical error lies inside the lexeme of another (an invalid byte
    inside a string or a comment, an escape inside a string), the inner one wins
    (DT-084): a UTF-8 sequence cut by the end of the file inside an unclosed
    string or block comment is E001, not E002 or E003. Between consecutive
    lexemes, the error of the first one wins, because the lexer stops there:
    [5té] is E004 on [5t], and [@é] is E001 on [@]. *)

type located = {
  tok : Tokens.token;
  startp : Lexing.position;
  endp : Lexing.position;
}
(** A token with the position of its first byte ([startp]) and of the byte after
    its last one ([endp]), as Menhir expects them. [pos_fname] is the file name
    given to {!tokenize}; [pos_cnum] is the byte offset in the source, byte
    order mark included. Use {!span} for the {!Loc.span}. *)

type outcome = { tokens : located list; error : Diagnostic.t option }
(** The result of {!tokenize}.
    - Without a lexical error, [error] is [None] and [tokens] ends with
      [Tokens.EOF].
    - Otherwise, [error] is the first lexical error, and [tokens] holds the
      tokens read before it, without [Tokens.EOF].

    The parser reports [error] only when it asks for the token that follows the
    last one in [tokens]. A syntax error earlier in the file is therefore
    reported first (DT-073, DT-081).

    A lexical error has no [expected], [found], [notes], [related] or [fixes] in
    milestone M1 (M1-04, DT-073). *)

val tokenize : file:string -> string -> outcome
(** [tokenize ~file source] reads the tokens of [source]. [file] is used only in
    the positions and spans. It never raises an exception. *)

val span_of_positions : Lexing.position -> Lexing.position -> Loc.span
(** [span_of_positions startp endp] converts two positions into a span of the
    file [startp.pos_fname]: the line is [pos_lnum] and the column is
    [pos_cnum - pos_bol + 1]. It is the only conversion from [Lexing.position]
    to {!Loc.span} (DT-015); the parser (JC-M1-006) uses it too. *)

val span : located -> Loc.span
(** [span l] is [span_of_positions l.startp l.endp]. *)

val to_string : Tokens.token -> string
(** A fixed text for each token, for tests and debugging. A token without a
    value gives its spelling in the source ([contract], [:=], [_]), which the
    E101 message (JC-M1-006) can reuse; [EOF] gives [end of file]. A token with
    a value gives its class and value: [LIDENT "x"], [UIDENT "Nat"], [NAT 5],
    [TEZ 5000000] (in mutez), [STRING "a\n"] (OCaml escapes), [ADDRESS "tz1"].
*)
