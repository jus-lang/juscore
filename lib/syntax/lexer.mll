(* Lexer of JusCore (architecture §5.2; language definition §3). The interface
   is in lexer.mli.

   No global mutable state (AGENTS.md, rule 5): the string buffer is an
   argument of the [string] rule, and the keywords are recognized by a [match].
   The only mutable value is the [Lexing.lexbuf] of each call to [tokenize].

   Pending points of the definition (third request to Jefferson, R1 to R3):
   the code marked PENDENTE-Rn has a provisional behavior, without test cases,
   submitted to the project lead (DT-083). *)

{
open Tokens

type located = {
  tok : Tokens.token;
  startp : Lexing.position;
  endp : Lexing.position;
}

type outcome = { tokens : located list; error : Diagnostic.t option }

exception Lex_error of Diagnostic.t

let span_of_positions (s : Lexing.position) (e : Lexing.position) : Loc.span =
  {
    Loc.file = s.pos_fname;
    start = { Loc.line = s.pos_lnum; col = s.pos_cnum - s.pos_bol + 1 };
    stop = { Loc.line = e.pos_lnum; col = e.pos_cnum - e.pos_bol + 1 };
  }

let span l = span_of_positions l.startp l.endp

let error code startp endp message =
  raise
    (Lex_error
       {
         Diagnostic.code;
         message;
         span = span_of_positions startp endp;
         expected = None;
         found = None;
         notes = [];
         related = [];
         fixes = [];
       })

(* Positions of the current lexeme, and a position [n] bytes further on the
   same line. *)
let startp = Lexing.lexeme_start_p
let endp = Lexing.lexeme_end_p
let shift (p : Lexing.position) n = { p with pos_cnum = p.pos_cnum + n }

let located lexbuf tok = { tok; startp = startp lexbuf; endp = endp lexbuf }

(* The code point of a well-formed UTF-8 sequence of 1 to 4 bytes. *)
let code_point u =
  let b i = Char.code u.[i] in
  match String.length u with
  | 1 -> b 0
  | 2 -> ((b 0 land 0x1F) lsl 6) lor (b 1 land 0x3F)
  | 3 ->
      ((b 0 land 0x0F) lsl 12) lor ((b 1 land 0x3F) lsl 6) lor (b 2 land 0x3F)
  | _ ->
      ((b 0 land 0x07) lsl 18)
      lor ((b 1 land 0x3F) lsl 12)
      lor ((b 2 land 0x3F) lsl 6)
      lor (b 3 land 0x3F)

(* Characters never shown raw in a message (T-LEX-80, DT-081): controls,
   the byte order mark, zero-width and direction characters. *)
let non_printable cp =
  cp <= 0x1F
  || (cp >= 0x7F && cp <= 0x9F)
  || cp = 0xFEFF
  || (cp >= 0x200B && cp <= 0x200F)
  || (cp >= 0x2028 && cp <= 0x202E)
  || (cp >= 0x2060 && cp <= 0x2064)
  || (cp >= 0x2066 && cp <= 0x206F)

let u_plus cp = Printf.sprintf "U+%04X" cp

let invalid_character lexbuf =
  let u = Lexing.lexeme lexbuf in
  let cp = code_point u in
  let shown = if non_printable cp then u_plus cp else "'" ^ u ^ "'" in
  error Code.E001 (startp lexbuf) (endp lexbuf) ("invalid character " ^ shown)

let invalid_utf8 startp endp =
  error Code.E001 startp endp "invalid UTF-8 byte sequence"

(* [\c]: the lexeme is the backslash followed by one whole character. *)
let invalid_escape lexbuf =
  let s = Lexing.lexeme lexbuf in
  let u = String.sub s 1 (String.length s - 1) in
  let cp = code_point u in
  let message =
    if non_printable cp then
      "invalid escape sequence: '\\' followed by " ^ u_plus cp
    else "invalid escape sequence '\\" ^ u ^ "'"
  in
  error Code.E005 (startp lexbuf) (endp lexbuf) message

let keyword_or_lident = function
  | "contract" -> CONTRACT
  | "structure" -> STRUCTURE
  | "inductive" -> INDUCTIVE
  | "where" -> WHERE
  | "end" -> END
  | "def" -> DEF
  | "entry" -> ENTRY
  | "requires" -> REQUIRES
  | "ensures" -> ENSURES
  | "let" -> LET
  | "in" -> IN
  | "if" -> IF
  | "then" -> THEN
  | "else" -> ELSE
  | "match" -> MATCH
  | "with" -> WITH
  | "true" -> TRUE
  | "false" -> FALSE
  | "_" -> UNDERSCORE
  | s -> LIDENT s

let max_mutez = Z.of_string "9223372036854775807"
let mutez_per_tez = Z.of_int 1_000_000

(* The digits of a numeric literal, without the [_] separators. *)
let digits num = Z.of_string (String.concat "" (String.split_on_char '_' num))

let number lexbuf num suffix =
  let lit = Lexing.lexeme lexbuf in
  let invalid message = error Code.E004 (startp lexbuf) (endp lexbuf) message in
  let tez mutez =
    if Z.gt mutez max_mutez then
      invalid
        (Printf.sprintf "tez literal '%s' exceeds the maximum of %s mutez" lit
           (Z.to_string max_mutez))
    else TEZ mutez
  in
  match suffix with
  | None -> NAT (digits num)
  | Some "tz" -> tez (Z.mul (digits num) mutez_per_tez)
  | Some "mutez" -> tez (digits num)
  | Some _ -> invalid ("invalid numeric literal '" ^ lit ^ "'")

let to_string = function
  | CONTRACT -> "contract"
  | STRUCTURE -> "structure"
  | INDUCTIVE -> "inductive"
  | WHERE -> "where"
  | END -> "end"
  | DEF -> "def"
  | ENTRY -> "entry"
  | REQUIRES -> "requires"
  | ENSURES -> "ensures"
  | LET -> "let"
  | IN -> "in"
  | IF -> "if"
  | THEN -> "then"
  | ELSE -> "else"
  | MATCH -> "match"
  | WITH -> "with"
  | TRUE -> "true"
  | FALSE -> "false"
  | LIDENT s -> Printf.sprintf "LIDENT %S" s
  | UIDENT s -> Printf.sprintf "UIDENT %S" s
  | NAT z -> "NAT " ^ Z.to_string z
  | TEZ z -> "TEZ " ^ Z.to_string z
  | STRING s -> Printf.sprintf "STRING %S" s
  | ADDRESS s -> Printf.sprintf "ADDRESS %S" s
  | LPAREN -> "("
  | RPAREN -> ")"
  | LBRACKET -> "["
  | RBRACKET -> "]"
  | LBRACE -> "{"
  | RBRACE -> "}"
  | COMMA -> ","
  | COLON -> ":"
  | COLONEQ -> ":="
  | DOT -> "."
  | BAR -> "|"
  | FATARROW -> "=>"
  | UNDERSCORE -> "_"
  | EQEQ -> "=="
  | NEQ -> "!="
  | LT -> "<"
  | LE -> "<="
  | GT -> ">"
  | GE -> ">="
  | PLUS -> "+"
  | MINUS -> "-"
  | STAR -> "*"
  | SLASH -> "/"
  | PERCENT -> "%"
  | ANDAND -> "&&"
  | OROR -> "||"
  | BANG -> "!"
  | EOF -> "end of file"
}

(* UTF-8 by table 3-7 of the Unicode standard (D-JUS-2026-11-29a). *)
let cont = ['\x80'-'\xBF']

let utf8_multi =
    ['\xC2'-'\xDF'] cont
  | '\xE0' ['\xA0'-'\xBF'] cont
  | ['\xE1'-'\xEC' '\xEE' '\xEF'] cont cont
  | '\xED' ['\x80'-'\x9F'] cont
  | '\xF0' ['\x90'-'\xBF'] cont cont
  | ['\xF1'-'\xF3'] cont cont cont
  | '\xF4' ['\x80'-'\x8F'] cont cont

(* Proper prefixes of the sequences above, including a lone lead byte: with
   the longest match, an ill-formed sequence gives its maximal subpart. *)
let utf8_truncated =
    ['\xC2'-'\xF4']
  | '\xE0' ['\xA0'-'\xBF']
  | ['\xE1'-'\xEC' '\xEE' '\xEF'] cont
  | '\xED' ['\x80'-'\x9F']
  | '\xF0' ['\x90'-'\xBF'] cont?
  | ['\xF1'-'\xF3'] cont cont?
  | '\xF4' ['\x80'-'\x8F'] cont?

(* Any byte that starts no well-formed sequence: continuation bytes, C0, C1
   and F5 to FF. Shorter than the rules above, so it only applies to them. *)
let bad_byte = ['\x80'-'\xFF']

let newline = '\n' | "\r\n"

(* ASCII controls other than TAB and LF; a lone CR is one of them
   (Q-M1-02, DT-079). *)
let control = ['\x00'-'\x08' '\x0B'-'\x1F' '\x7F']

let printable = ['\x20'-'\x7E']
let digit = ['0'-'9']
let alnum = ['A'-'Z' 'a'-'z' '0'-'9']
let ident_rest = ['A'-'Z' 'a'-'z' '0'-'9' '_']

rule token = parse
  | [' ' '\t']+ { token lexbuf }
  | newline { Lexing.new_line lexbuf; token lexbuf }
  | "--" { line_comment lexbuf; token lexbuf }
  | "/-" { block_comment (startp lexbuf) lexbuf; token lexbuf }
  | '"'
      { let s = startp lexbuf in
        let v = string (Buffer.create 16) s lexbuf in
        { tok = STRING v; startp = s; endp = endp lexbuf } }
  | '@' (alnum+ as a) { located lexbuf (ADDRESS a) }
  | (digit (digit | '_')* as num)
    ((['A'-'Z' 'a'-'z'] ident_rest*) as suffix)?
      { located lexbuf (number lexbuf num suffix) }
  | ['a'-'z' '_'] ident_rest* as s { located lexbuf (keyword_or_lident s) }
  | ['A'-'Z'] ident_rest* as s { located lexbuf (UIDENT s) }
  | "(" { located lexbuf LPAREN }
  | ")" { located lexbuf RPAREN }
  | "[" { located lexbuf LBRACKET }
  | "]" { located lexbuf RBRACKET }
  | "{" { located lexbuf LBRACE }
  | "}" { located lexbuf RBRACE }
  | "," { located lexbuf COMMA }
  | ":" { located lexbuf COLON }
  | ":=" { located lexbuf COLONEQ }
  | "." { located lexbuf DOT }
  | "|" { located lexbuf BAR }
  | "=>" { located lexbuf FATARROW }
  | "==" { located lexbuf EQEQ }
  | "!=" { located lexbuf NEQ }
  | "<" { located lexbuf LT }
  | "<=" { located lexbuf LE }
  | ">" { located lexbuf GT }
  | ">=" { located lexbuf GE }
  | "+" { located lexbuf PLUS }
  | "-" { located lexbuf MINUS }
  | "*" { located lexbuf STAR }
  | "/" { located lexbuf SLASH }
  | "%" { located lexbuf PERCENT }
  | "&&" { located lexbuf ANDAND }
  | "||" { located lexbuf OROR }
  | "!" { located lexbuf BANG }
  | eof { located lexbuf EOF }
  (* Everything below is E001 (definition §3.1; Q-M1-06): the @ without an
     address, ASCII characters that start no token, controls, characters
     outside ASCII and malformed UTF-8. *)
  | printable | control | utf8_multi { invalid_character lexbuf }
  | utf8_truncated | bad_byte { invalid_utf8 (startp lexbuf) (endp lexbuf) }

(* From after [--] to the end of the line. The line break is consumed here. *)
and line_comment = parse
  | newline { Lexing.new_line lexbuf }
  | eof { () }
  | (printable | '\t' | utf8_multi)+ { line_comment lexbuf }
  (* PENDENTE-R3: TAB, C1 controls, U+2028/U+2029 and direction characters
     are accepted in comments (provisional, DT-083). *)
  | control { invalid_character lexbuf }
  | utf8_truncated | bad_byte { invalid_utf8 (startp lexbuf) (endp lexbuf) }

(* From after [/-] to after [-/]; [start] is the position of [/-]. *)
and block_comment start = parse
  | "-/" { () }
  | newline { Lexing.new_line lexbuf; block_comment start lexbuf }
  | eof { error Code.E003 start (startp lexbuf) "unterminated block comment" }
  | printable | '\t' | utf8_multi { block_comment start lexbuf }
  (* PENDENTE-R3: as in [line_comment]. *)
  | control { invalid_character lexbuf }
  | utf8_truncated | bad_byte { invalid_utf8 (startp lexbuf) (endp lexbuf) }

(* From after the opening quote to after the closing one; [start] is the
   position of the opening quote. Returns the value of the string. *)
and string buf start = parse
  | '"' { Buffer.contents buf }
  | "\\\"" { Buffer.add_char buf '"'; string buf start lexbuf }
  | "\\\\" { Buffer.add_char buf '\\'; string buf start lexbuf }
  | "\\n" { Buffer.add_char buf '\n'; string buf start lexbuf }
  | '\\' (printable | utf8_multi) { invalid_escape lexbuf }
  (* PENDENTE-R3: TAB is accepted in strings (provisional, DT-083); after a
     backslash, it is an invalid escape. *)
  | "\\\t" { invalid_escape lexbuf }
  (* PENDENTE-R1: a backslash followed by a line break is E005 on the
     backslash, by the rule of DT-084: the escape lies inside the string
     (provisional, DT-083). *)
  | '\\' newline
      { error Code.E005 (startp lexbuf) (shift (startp lexbuf) 1)
          "invalid escape sequence: '\\' followed by a line break" }
  (* PENDENTE-R2: a backslash followed by a control or by malformed UTF-8 is
     E001 on what follows the backslash, by the rule of DT-084: the byte lies
     inside the escape (provisional, DT-083). *)
  | '\\' control
      { error Code.E001 (shift (startp lexbuf) 1) (endp lexbuf)
          ("invalid character "
          ^ u_plus (Char.code (Lexing.lexeme_char lexbuf 1))) }
  | '\\' (utf8_truncated | bad_byte)
      { invalid_utf8 (shift (startp lexbuf) 1) (endp lexbuf) }
  (* A backslash at the end of the file (Q-M1-03, DT-079). *)
  | '\\' { error Code.E002 start (endp lexbuf) "unterminated string literal" }
  (* A raw line break ends the string before it (Q-M1-03, DT-079; DT-081). *)
  | newline { error Code.E002 start (startp lexbuf) "unterminated string literal" }
  | eof { error Code.E002 start (startp lexbuf) "unterminated string literal" }
  | (printable # ['"' '\\'] | '\t' | utf8_multi)+ as s
      { Buffer.add_string buf s; string buf start lexbuf }
  (* PENDENTE-R3: as in [line_comment]. *)
  | control { invalid_character lexbuf }
  | utf8_truncated | bad_byte { invalid_utf8 (startp lexbuf) (endp lexbuf) }

(* A byte order mark at the very start of the file is skipped, and line 1
   starts after it, so that it does not count in the columns
   (D-JUS-2026-11-29a). *)
and bom = parse
  | "\xEF\xBB\xBF"
      { let p = lexbuf.Lexing.lex_curr_p in
        lexbuf.Lexing.lex_curr_p <- { p with pos_bol = p.pos_cnum } }
  | "" { () }

{
let tokenize ~file source =
  let lexbuf = Lexing.from_string ~with_positions:true source in
  Lexing.set_filename lexbuf file;
  bom lexbuf;
  let rec loop acc =
    match token lexbuf with
    | { tok = EOF; _ } as l -> { tokens = List.rev (l :: acc); error = None }
    | l -> loop (l :: acc)
    | exception Lex_error d -> { tokens = List.rev acc; error = Some d }
  in
  loop []
}
