(* Driver of the Menhir parser over the tokens of [Lexer.tokenize]
   (architecture §5.3). The interface and the decisions are in parse.mli.

   No global mutable state (AGENTS.md, rule 5): the checkpoints of Menhir are
   persistent values, and the only top-level values are constant lists. *)

open Tokens
module I = Parser.MenhirInterpreter

(* A token for each terminal, for [I.acceptable]. The match is exhaustive: a
   new token breaks the compilation here. *)
let token_of_terminal : type a.
    a Tokens.MenhirInterpreter.terminal -> token option =
  let open Tokens.MenhirInterpreter in
  function
  | T_error -> None
  | T_CONTRACT -> Some CONTRACT
  | T_STRUCTURE -> Some STRUCTURE
  | T_INDUCTIVE -> Some INDUCTIVE
  | T_WHERE -> Some WHERE
  | T_END -> Some END
  | T_DEF -> Some DEF
  | T_ENTRY -> Some ENTRY
  | T_REQUIRES -> Some REQUIRES
  | T_ENSURES -> Some ENSURES
  | T_LET -> Some LET
  | T_IN -> Some IN
  | T_IF -> Some IF
  | T_THEN -> Some THEN
  | T_ELSE -> Some ELSE
  | T_MATCH -> Some MATCH
  | T_WITH -> Some WITH
  | T_TRUE -> Some TRUE
  | T_FALSE -> Some FALSE
  | T_LIDENT -> Some (LIDENT "")
  | T_UIDENT -> Some (UIDENT "")
  | T_NAT -> Some (NAT Z.zero)
  | T_TEZ -> Some (TEZ Z.zero)
  | T_STRING -> Some (STRING "")
  | T_ADDRESS -> Some (ADDRESS "")
  | T_LPAREN -> Some LPAREN
  | T_RPAREN -> Some RPAREN
  | T_LBRACKET -> Some LBRACKET
  | T_RBRACKET -> Some RBRACKET
  | T_LBRACE -> Some LBRACE
  | T_RBRACE -> Some RBRACE
  | T_COMMA -> Some COMMA
  | T_COLON -> Some COLON
  | T_COLONEQ -> Some COLONEQ
  | T_DOT -> Some DOT
  | T_BAR -> Some BAR
  | T_FATARROW -> Some FATARROW
  | T_UNDERSCORE -> Some UNDERSCORE
  | T_EQEQ -> Some EQEQ
  | T_NEQ -> Some NEQ
  | T_LT -> Some LT
  | T_LE -> Some LE
  | T_GT -> Some GT
  | T_GE -> Some GE
  | T_PLUS -> Some PLUS
  | T_MINUS -> Some MINUS
  | T_STAR -> Some STAR
  | T_SLASH -> Some SLASH
  | T_PERCENT -> Some PERCENT
  | T_ANDAND -> Some ANDAND
  | T_OROR -> Some OROR
  | T_BANG -> Some BANG
  | T_EOF -> Some EOF

(* One token of each terminal of the grammar. *)
let all_tokens =
  I.foreach_terminal
    (fun x acc ->
      match x with
      | I.X (I.T t) -> (
          match token_of_terminal t with Some tok -> tok :: acc | None -> acc)
      | I.X (I.N _) -> acc)
    []

(* How an expected token is shown in the E101 message (parse.mli). [eof] is
   the text of the end of the input: [end of file], or [end of expression]
   for [parse_expr] (DT-088). *)
let expected_text ?(eof = "end of file") = function
  | EOF -> eof
  | LIDENT _ -> "lowercase identifier"
  | UIDENT _ -> "uppercase identifier"
  | NAT _ -> "number"
  | TEZ _ -> "tez literal"
  | STRING _ -> "string literal"
  | ADDRESS _ -> "address literal"
  | t -> "'" ^ Lexer.to_string t ^ "'"

(* The categories of the E101 message (DT-073, revised by DT-076): when every
   token that starts an expression (or a pattern) is expected, the category
   replaces them. T-PAR-55 checks these lists against the grammar. *)
let categories =
  [
    ( "expression",
      List.map expected_text
        [
          LET;
          IF;
          MATCH;
          TRUE;
          FALSE;
          NAT Z.zero;
          TEZ Z.zero;
          STRING "";
          ADDRESS "";
          LIDENT "";
          UIDENT "";
          LPAREN;
          LBRACE;
          LBRACKET;
          BANG;
        ] );
    ("pattern", List.map expected_text [ UNDERSCORE; UIDENT "" ]);
  ]

let group shown =
  List.fold_left
    (fun shown (name, members) ->
      if List.for_all (fun m -> List.mem m shown) members then
        name :: List.filter (fun s -> not (List.mem s members)) shown
      else shown)
    shown categories

(* How the token found is shown: its spelling, or its source text. *)
let found_text ~source ~eof (l : Lexer.located) =
  match l.tok with
  | EOF -> eof
  | LIDENT _ | UIDENT _ | NAT _ | TEZ _ | STRING _ | ADDRESS _ ->
      let a = l.startp.pos_cnum and b = l.endp.pos_cnum in
      if 0 <= a && a <= b && b <= String.length source then
        "'" ^ String.sub source a (b - a) ^ "'"
      else "'" ^ Lexer.to_string l.tok ^ "'"
  | t -> "'" ^ Lexer.to_string t ^ "'"

(* The fix for an uppercase identifier followed by empty parentheses
   (Q-M1-01, DT-079): [seen] holds the tokens offered to the parser, the
   offending one first. *)
let empty_parens_fix (seen : Lexer.located list) =
  match seen with
  | { tok = RPAREN; endp; _ }
    :: { tok = LPAREN; startp; _ }
    :: { tok = UIDENT _; _ }
    :: _ ->
      [
        {
          Diagnostic.description = "remove the empty parentheses";
          edits =
            [
              {
                Diagnostic.span = Lexer.span_of_positions startp endp;
                text = "";
              };
            ];
        };
      ]
  | _ -> []

(* E101 on the token [l], offered at the checkpoint [cp]. *)
let syntax_error ~source ~eof cp (l : Lexer.located) seen =
  let expected =
    all_tokens
    |> List.filter (fun t -> I.acceptable cp t l.startp)
    |> List.map (expected_text ~eof)
    |> List.sort_uniq compare |> group |> List.sort_uniq compare
  in
  {
    Diagnostic.code = Code.E101;
    message =
      Printf.sprintf "unexpected %s; expected one of: %s"
        (found_text ~source ~eof l)
        (String.concat ", " expected);
    span = Lexer.span l;
    expected = None;
    found = None;
    notes = [];
    related = [];
    fixes = empty_parens_fix seen;
  }

(* The open blocks on the stack, innermost first, with the span of their
   keyword (plan of M1, 5.2; DT-089): an open [match] is the element
   [match_header], which starts at the keyword; [structure] and [inductive]
   stay on the stack as terminals until their [end]. *)
let open_blocks env =
  (* [ends]: the [end] tokens already on the stack above, whose block is not
     reduced yet (the parser reduces it only after the next token). Each one
     closes the nearest block below it. *)
  let rec go env ends acc =
    match I.top env with
    | None -> List.rev acc
    | Some (I.Element (s, _, startp, endp)) -> (
        let block keyword stop =
          if ends > 0 then (ends - 1, acc)
          else (ends, (keyword, Lexer.span_of_positions startp stop) :: acc)
        in
        let ends, acc =
          match I.incoming_symbol s with
          | I.T Tokens.MenhirInterpreter.T_END -> (ends + 1, acc)
          | I.N I.N_match_header ->
              block "match" { startp with pos_cnum = startp.pos_cnum + 5 }
          | I.T Tokens.MenhirInterpreter.T_STRUCTURE -> block "structure" endp
          | I.T Tokens.MenhirInterpreter.T_INDUCTIVE -> block "inductive" endp
          | _ -> (ends, acc)
        in
        match I.pop env with
        | None -> List.rev acc
        | Some env -> go env ends acc)
  in
  go env 0 []

let rec settle cp =
  match (cp : _ I.checkpoint) with
  | I.Shifting _ | I.AboutToReduce _ -> settle (I.resume cp)
  | _ -> cp

(* The criterion of E102 (plan of M1, 5.2, finding D of DT-073): [end] is
   acceptable at [cp], and inserting from 1 to [k] [end] makes the token [l]
   acceptable. The checkpoints are persistent: nothing is changed. *)
let closed_by_ends cp (l : Lexer.located) k =
  let rec go cp i =
    i <= k
    &&
    match settle (I.offer cp (END, l.startp, l.startp)) with
    | I.InputNeeded _ as cp -> I.acceptable cp l.tok l.startp || go cp (i + 1)
    | _ -> false
  in
  I.acceptable cp END l.startp && go cp 1

let header_message = "a file must start with exactly one 'contract' header"

(* A syntax error on the token [l], offered at the checkpoint [cp]: E103,
   E102 or E101 (plan of M1, 5.2; DT-076). [header] is false for
   [parse_expr], where there is no [contract] header. *)
let classify ~source ~eof ~header cp (l : Lexer.located) seen =
  let error code span message =
    {
      Diagnostic.code;
      message;
      span;
      expected = None;
      found = None;
      notes = [];
      related = [];
      fixes = [];
    }
  in
  let starts_decl = [ STRUCTURE; INDUCTIVE; DEF; ENTRY; EOF ] in
  if header && List.length seen = 1 then
    (* The first token is not [contract]. *)
    error Code.E103 (Lexer.span l) header_message
  else if
    header
    && (match l.tok with CONTRACT -> true | _ -> false)
    && List.exists (fun t -> I.acceptable cp t l.startp) starts_decl
  then
    (* A repeated [contract] where a declaration could start (DT-076). *)
    error Code.E103 (Lexer.span l) header_message
  else
    let blocks =
      match cp with I.InputNeeded env -> open_blocks env | _ -> []
    in
    match blocks with
    | (keyword, span) :: _ when closed_by_ends cp l (List.length blocks) ->
        error Code.E102 span
          (Printf.sprintf "'%s' starting here is not closed with 'end'" keyword)
    | _ -> syntax_error ~source ~eof cp l seen

(* [last] is the last checkpoint that asked for a token, with the token
   offered to it. *)
let rec loop ~source ~eof ~header ~lex_error tokens seen last cp =
  match (cp : _ I.checkpoint) with
  | I.InputNeeded _ -> (
      match tokens with
      | (l : Lexer.located) :: rest ->
          loop ~source ~eof ~header ~lex_error rest (l :: seen) (cp, l)
            (I.offer cp (l.tok, l.startp, l.endp))
      | [] -> (
          match lex_error with
          | Some d -> Error [ d ]
          | None ->
              (* Unreachable: the tokens end with EOF, after which the parser
                 asks for nothing. Kept total: an error at the end. *)
              let _, (l : Lexer.located) = last in
              let at_end = { l with tok = EOF; startp = l.endp } in
              Error [ syntax_error ~source ~eof cp at_end seen ]))
  | I.Shifting _ | I.AboutToReduce _ ->
      loop ~source ~eof ~header ~lex_error tokens seen last (I.resume cp)
  | I.HandlingError _ | I.Rejected ->
      let cp_in, l = last in
      Error [ classify ~source ~eof ~header cp_in l seen ]
  | I.Accepted v -> Ok v

let parse_program ~file source =
  let o = Lexer.tokenize ~file source in
  let p0 =
    match o.tokens with
    | l :: _ -> l.startp
    | [] -> { Lexing.pos_fname = file; pos_lnum = 1; pos_bol = 0; pos_cnum = 0 }
  in
  let cp = Parser.Incremental.program p0 in
  let start = { Lexer.tok = EOF; startp = p0; endp = p0 } in
  loop ~source ~eof:"end of file" ~header:true ~lex_error:o.error o.tokens []
    (cp, start) cp

let parse_expr ~source ~after tokens =
  let tokens =
    List.filter
      (fun (l : Lexer.located) -> match l.tok with EOF -> false | _ -> true)
      tokens
  in
  let p = match List.rev tokens with l :: _ -> l.endp | [] -> after in
  let eof = { Lexer.tok = EOF; startp = p; endp = p } in
  let cp = Parser.Incremental.expr_only after in
  let start = { Lexer.tok = EOF; startp = after; endp = after } in
  loop ~source ~eof:"end of expression" ~header:false ~lex_error:None
    (tokens @ [ eof ]) [] (cp, start) cp
