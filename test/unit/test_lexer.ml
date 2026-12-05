(* Casos T-LEX-01 a T-LEX-83 de specs/M1-testes.md, versão 1.5 (JC-M1-005),
   exceto os bloqueados T-LEX-71 a 74 (R1 a R3 do terceiro envio). Os casos
   D são transcritos com o valor proposto na especificação e revistos com o
   lexer.mli. *)

open Tokens

let file = "t.jus"

let sp (l1, c1) (l2, c2) =
  {
    Loc.file;
    start = { Loc.line = l1; col = c1 };
    stop = { Loc.line = l2; col = c2 };
  }

let pp_span fmt (x : Loc.span) =
  Format.fprintf fmt "[%d:%d-%d:%d]" x.start.line x.start.col x.stop.line
    x.stop.col

let span_t = Alcotest.testable pp_span ( = )
let pp_tok fmt (t, s) = Format.fprintf fmt "%s %a" (Lexer.to_string t) pp_span s
let tok_t = Alcotest.testable pp_tok ( = )

(* [lex s] da especificação: os tokens com spans até o EOF, ou o único
   diagnóstico léxico. Antes, confere o contrato do [outcome] (DT-081): termina
   em EOF se e só se não houver erro. *)
type res = Toks of (Tokens.token * Loc.span) list | Err of Diagnostic.t

let lex s =
  let o = Lexer.tokenize ~file s in
  let ends_with_eof =
    match List.rev o.tokens with
    | { Lexer.tok = EOF; _ } :: _ -> true
    | _ -> false
  in
  (match o.error with
  | None -> if not ends_with_eof then Alcotest.failf "%S: sem erro e sem EOF" s
  | Some _ -> if ends_with_eof then Alcotest.failf "%S: erro depois do EOF" s);
  match o.error with
  | None -> Toks (List.map (fun l -> (l.Lexer.tok, Lexer.span l)) o.tokens)
  | Some d -> Err d

let toks name s expected =
  match lex s with
  | Toks l -> Alcotest.check (Alcotest.list tok_t) name expected l
  | Err d ->
      Alcotest.failf "%s: esperava tokens, veio %s %a" name
        (Code.to_string d.code) pp_span d.span

(* Um erro com o código e o span; a mensagem, se dada; sem notes, related nem
   fixes, se [bare]. *)
let err ?message ?(bare = false) name s code span =
  match lex s with
  | Err d ->
      Alcotest.(check string)
        (name ^ " código") (Code.to_string code) (Code.to_string d.code);
      Alcotest.check span_t (name ^ " span") span d.span;
      Option.iter
        (fun m -> Alcotest.(check string) (name ^ " mensagem") m d.message)
        message;
      if bare then begin
        Alcotest.(check int) (name ^ " notes") 0 (List.length d.notes);
        Alcotest.(check int) (name ^ " related") 0 (List.length d.related);
        Alcotest.(check int) (name ^ " fixes") 0 (List.length d.fixes)
      end
  | Toks l ->
      Alcotest.failf "%s: esperava %s, vieram %d tokens" name
        (Code.to_string code) (List.length l)

(* Um token sozinho de [n] bytes na linha 1, seguido do EOF. *)
let alone t n = [ (t, sp (1, 1) (1, n + 1)); (EOF, sp (1, n + 1) (1, n + 1)) ]
let z = Z.of_string

(* B.1 Tokens *)

let keywords =
  [
    ("contract", CONTRACT);
    ("structure", STRUCTURE);
    ("inductive", INDUCTIVE);
    ("where", WHERE);
    ("end", END);
    ("def", DEF);
    ("entry", ENTRY);
    ("requires", REQUIRES);
    ("ensures", ENSURES);
    ("let", LET);
    ("in", IN);
    ("if", IF);
    ("then", THEN);
    ("else", ELSE);
    ("match", MATCH);
    ("with", WITH);
    ("true", TRUE);
    ("false", FALSE);
  ]

let t_lex_01 () =
  Alcotest.(check int) "T-LEX-01 são 18" 18 (List.length keywords);
  List.iter
    (fun (s, t) -> toks ("T-LEX-01 " ^ s) s (alone t (String.length s)))
    keywords

let t_lex_02 () =
  List.iter
    (fun s -> toks ("T-LEX-02 " ^ s) s (alone (LIDENT s) (String.length s)))
    [ "storage"; "ctx"; "result"; "tz"; "mutez"; "contracts"; "endx"; "iff" ]

let t_lex_03 () =
  List.iter
    (fun s -> toks ("T-LEX-03 " ^ s) s (alone (UIDENT s) (String.length s)))
    [ "Contract"; "A_b9"; "Nat" ]

let t_lex_04 () =
  List.iter
    (fun s -> toks ("T-LEX-04 " ^ s) s (alone (LIDENT s) (String.length s)))
    [ "_x"; "x_1"; "x9Y"; "__" ]

let t_lex_05 () = toks "T-LEX-05" "_" (alone UNDERSCORE 1)

let symbols =
  [
    ("(", LPAREN);
    (")", RPAREN);
    ("[", LBRACKET);
    ("]", RBRACKET);
    ("{", LBRACE);
    ("}", RBRACE);
    (",", COMMA);
    (":", COLON);
    (":=", COLONEQ);
    (".", DOT);
    ("|", BAR);
    ("=>", FATARROW);
    ("==", EQEQ);
    ("!=", NEQ);
    ("<", LT);
    ("<=", LE);
    (">", GT);
    (">=", GE);
    ("+", PLUS);
    ("-", MINUS);
    ("*", STAR);
    ("/", SLASH);
    ("%", PERCENT);
    ("&&", ANDAND);
    ("||", OROR);
    ("!", BANG);
  ]

let t_lex_06 () =
  (* Os símbolos da §3.6, menos [_] (T-LEX-05) e [@] (T-LEX-07). *)
  Alcotest.(check int) "T-LEX-06 são 26" 26 (List.length symbols);
  List.iter
    (fun (s, t) -> toks ("T-LEX-06 " ^ s) s (alone t (String.length s)))
    symbols

let t_lex_07 () =
  List.iter
    (fun s -> err ("T-LEX-07 " ^ s) s E001 (sp (1, 1) (1, 2)))
    [ "@"; "@ x"; "@_" ]

let t_lex_08 () =
  toks "T-LEX-08" "@tz1VSUr8wwNhLAzempoch5d6hLRiTh8Cjcjb"
    (alone (ADDRESS "tz1VSUr8wwNhLAzempoch5d6hLRiTh8Cjcjb") 37)

let t_lex_09 () =
  toks "T-LEX-09 @1" "@1" (alone (ADDRESS "1") 2);
  toks "T-LEX-09 @a_b" "@a_b"
    [
      (ADDRESS "a", sp (1, 1) (1, 3));
      (LIDENT "_b", sp (1, 3) (1, 5));
      (EOF, sp (1, 5) (1, 5));
    ]

(* B.2 Token mais longo e espaços *)

let t_lex_10 () =
  toks "T-LEX-10" "a--b"
    [ (LIDENT "a", sp (1, 1) (1, 2)); (EOF, sp (1, 5) (1, 5)) ]

let t_lex_11 () =
  toks "T-LEX-11" "a/-b-/c"
    [
      (LIDENT "a", sp (1, 1) (1, 2));
      (LIDENT "c", sp (1, 7) (1, 8));
      (EOF, sp (1, 8) (1, 8));
    ]

let t_lex_12 () =
  toks "T-LEX-12" "|||"
    [
      (OROR, sp (1, 1) (1, 3)); (BAR, sp (1, 3) (1, 4)); (EOF, sp (1, 4) (1, 4));
    ]

let t_lex_13 () =
  toks "T-LEX-13" "a:=b"
    [
      (LIDENT "a", sp (1, 1) (1, 2));
      (COLONEQ, sp (1, 2) (1, 4));
      (LIDENT "b", sp (1, 4) (1, 5));
      (EOF, sp (1, 5) (1, 5));
    ]

let t_lex_14 () =
  let two s a b =
    toks ("T-LEX-14 " ^ s) s
      [ (a, sp (1, 1) (1, 3)); (b, sp (1, 3) (1, 4)); (EOF, sp (1, 4) (1, 4)) ]
  in
  two "!=!" NEQ BANG;
  two "<=>" LE GT;
  two "==>" EQEQ GT

let t_lex_15 () =
  toks "T-LEX-15" "a-/b"
    [
      (LIDENT "a", sp (1, 1) (1, 2));
      (MINUS, sp (1, 2) (1, 3));
      (SLASH, sp (1, 3) (1, 4));
      (LIDENT "b", sp (1, 4) (1, 5));
      (EOF, sp (1, 5) (1, 5));
    ]

let t_lex_16 () = toks "T-LEX-16" "" [ (EOF, sp (1, 1) (1, 1)) ]

let t_lex_17 () =
  toks "T-LEX-17 tab" "\tx"
    [ (LIDENT "x", sp (1, 2) (1, 3)); (EOF, sp (1, 3) (1, 3)) ];
  toks "T-LEX-17 linha" "x\n  y"
    [
      (LIDENT "x", sp (1, 1) (1, 2));
      (LIDENT "y", sp (2, 3) (2, 4));
      (EOF, sp (2, 4) (2, 4));
    ];
  toks "T-LEX-17 fim" "x\n"
    [ (LIDENT "x", sp (1, 1) (1, 2)); (EOF, sp (2, 1) (2, 1)) ]

let t_lex_18 () =
  toks "T-LEX-18" "\"é\" x"
    [
      (STRING "é", sp (1, 1) (1, 5));
      (LIDENT "x", sp (1, 6) (1, 7));
      (EOF, sp (1, 7) (1, 7));
    ]

(* B.3 Comentários *)

let x_at (l, c) =
  [ (LIDENT "x", sp (l, c) (l, c + 1)); (EOF, sp (l, c + 1) (l, c + 1)) ]

let t_lex_20 () = toks "T-LEX-20" "-- é\nx" (x_at (2, 1))

let t_lex_21 () =
  toks "T-LEX-21" "x -- c"
    [ (LIDENT "x", sp (1, 1) (1, 2)); (EOF, sp (1, 7) (1, 7)) ]

let t_lex_22 () = toks "T-LEX-22" "/- é -/x" (x_at (1, 9))
let t_lex_23 () = toks "T-LEX-23" "/-\n-/x" (x_at (2, 3))
let t_lex_24 () = toks "T-LEX-24" "/- /- -/ x" (x_at (1, 10))

let t_lex_25 () =
  toks "T-LEX-25" "/- a -/ -/"
    [
      (MINUS, sp (1, 9) (1, 10));
      (SLASH, sp (1, 10) (1, 11));
      (EOF, sp (1, 11) (1, 11));
    ]

let t_lex_26 () =
  toks "T-LEX-26 linha" "-- a /- b\nx" (x_at (2, 1));
  toks "T-LEX-26 bloco" "/- a -- b -/x" (x_at (1, 13))

let t_lex_27 () = err "T-LEX-27" "/- a" E003 (sp (1, 1) (1, 5))

let t_lex_28 () =
  err "T-LEX-28 x /-" "x /-\n" E003 (sp (1, 3) (2, 1));
  err "T-LEX-28 a/-b" "a/-b" E003 (sp (1, 2) (1, 5))

let t_lex_29 () =
  err ~message:"unterminated block comment" "T-LEX-29" "/- a" E003
    (sp (1, 1) (1, 5))

(* B.4 Literais numéricos *)

let t_lex_30 () =
  toks "T-LEX-30 0" "0" (alone (NAT Z.zero) 1);
  toks "T-LEX-30 007" "007" (alone (NAT (z "7")) 3);
  toks "T-LEX-30 1_000" "1_000" (alone (NAT (z "1000")) 5)

let t_lex_31 () =
  let s = "123456789012345678901234567890" in
  toks "T-LEX-31" s (alone (NAT (z s)) 30)

let t_lex_32 () =
  toks "T-LEX-32 5.0" "5.0"
    [
      (NAT (z "5"), sp (1, 1) (1, 2));
      (DOT, sp (1, 2) (1, 3));
      (NAT Z.zero, sp (1, 3) (1, 4));
      (EOF, sp (1, 4) (1, 4));
    ];
  toks "T-LEX-32 x5" "x5" (alone (LIDENT "x5") 2);
  toks "T-LEX-32 x5tz" "x5tz" (alone (LIDENT "x5tz") 4)

let t_lex_33 () =
  toks "T-LEX-33 5tz" "5tz" (alone (TEZ (z "5000000")) 3);
  toks "T-LEX-33 0tz" "0tz" (alone (TEZ Z.zero) 3);
  toks "T-LEX-33 250mutez" "250mutez" (alone (TEZ (z "250")) 8);
  toks "T-LEX-33 0mutez" "0mutez" (alone (TEZ Z.zero) 6);
  toks "T-LEX-33 1_000tz" "1_000tz" (alone (TEZ (z "1000000000")) 7)

let t_lex_34 () =
  toks "T-LEX-34" "9223372036854775807mutez"
    (alone (TEZ (z "9223372036854775807")) 24)

let t_lex_35 () =
  toks "T-LEX-35" "9223372036854tz" (alone (TEZ (z "9223372036854000000")) 15)

let t_lex_36 () =
  toks "T-LEX-36" "5 tz"
    [
      (NAT (z "5"), sp (1, 1) (1, 2));
      (LIDENT "tz", sp (1, 3) (1, 5));
      (EOF, sp (1, 5) (1, 5));
    ]

let invalid_num lit = "invalid numeric literal '" ^ lit ^ "'"

let t_lex_37 () =
  err ~message:(invalid_num "5tez") ~bare:true "T-LEX-37" "5tez" E004
    (sp (1, 1) (1, 5))

let t_lex_38 () =
  List.iter
    (fun (s, stop) ->
      err ~message:(invalid_num s) ("T-LEX-38 " ^ s) s E004
        (sp (1, 1) (1, stop)))
    [ ("5TZ", 4); ("5x", 3); ("5mutezz", 8) ]

let t_lex_39 () =
  err "T-LEX-39" "9223372036854775808mutez" E004 (sp (1, 1) (1, 25))

let t_lex_40 () =
  err "T-LEX-40 13 dígitos" "9223372036855tz" E004 (sp (1, 1) (1, 16));
  err "T-LEX-40 20 dígitos" "99999999999999999999tz" E004 (sp (1, 1) (1, 23))

let t_lex_41 () =
  err
    ~message:
      "tez literal '9223372036855tz' exceeds the maximum of \
       9223372036854775807 mutez"
    ~bare:true "T-LEX-41" "9223372036855tz" E004
    (sp (1, 1) (1, 16))

let t_lex_42 () =
  toks "T-LEX-42 5_" "5_" (alone (NAT (z "5")) 2);
  toks "T-LEX-42 1__0" "1__0" (alone (NAT (z "10")) 4);
  toks "T-LEX-42 5_tz" "5_tz" (alone (TEZ (z "5000000")) 4);
  err "T-LEX-42 5tz2" "5tz2" E004 (sp (1, 1) (1, 5));
  err "T-LEX-42 5tz_" "5tz_" E004 (sp (1, 1) (1, 5));
  err "T-LEX-42 5mutez0" "5mutez0" E004 (sp (1, 1) (1, 8))

let t_lex_43 () =
  let s = "99999999999999999999tez" in
  err ~message:(invalid_num s) "T-LEX-43" s E004 (sp (1, 1) (1, 24))

(* B.5 Strings e escapes *)

let t_lex_50 () =
  toks "T-LEX-50 abc" "\"abc\"" (alone (STRING "abc") 5);
  toks "T-LEX-50 vazia" "\"\"" (alone (STRING "") 2)

let t_lex_51 () = toks "T-LEX-51" "\"a\\nb\"" (alone (STRING "a\nb") 6)

let t_lex_52 () =
  toks "T-LEX-52 aspas" "\"\\\"\"" (alone (STRING "\"") 4);
  toks "T-LEX-52 barra" "\"\\\\\"" (alone (STRING "\\") 4)

let t_lex_53 () =
  toks "T-LEX-53 --" "\"-- x\"" (alone (STRING "-- x") 6);
  toks "T-LEX-53 /-" "\"/- x\"" (alone (STRING "/- x") 6)

let t_lex_54 () =
  err ~message:"invalid escape sequence '\\t'" "T-LEX-54" "\"\\t\"" E005
    (sp (1, 2) (1, 4))

let t_lex_55 () = err "T-LEX-55" "\"\\q\"" E005 (sp (1, 2) (1, 4))
let t_lex_56 () = err "T-LEX-56" "\"\\t" E005 (sp (1, 2) (1, 4))

let t_lex_57 () =
  err "T-LEX-57 abc" "\"abc" E002 (sp (1, 1) (1, 5));
  err "T-LEX-57 x a" "x \"a" E002 (sp (1, 3) (1, 5))

let t_lex_58 () =
  err ~message:"unterminated string literal" "T-LEX-58" "\"abc" E002
    (sp (1, 1) (1, 5))

let t_lex_59 () =
  err "T-LEX-59 quebra crua" "\"a\nb\"" E002 (sp (1, 1) (1, 3));
  err "T-LEX-59 CRLF cru" "\"a\r\nb\"" E002 (sp (1, 1) (1, 3));
  err "T-LEX-59 barra no fim" "\"\\" E002 (sp (1, 1) (1, 3));
  err ~message:"invalid escape sequence '\\é'" "T-LEX-59 barra é" "\"\\é\"" E005
    (sp (1, 2) (1, 5))

(* B.6 Caracteres inválidos, UTF-8 e BOM *)

let t_lex_60 () =
  err "T-LEX-60 é" "é" E001 (sp (1, 1) (1, 3));
  err ~message:"invalid character '§'" "T-LEX-60 §" "x § y" E001
    (sp (1, 3) (1, 5));
  err "T-LEX-60 →" "→" E001 (sp (1, 1) (1, 4))

let t_lex_61 () = err "T-LEX-61" "é é" E001 (sp (1, 1) (1, 3))

let t_lex_62 () =
  List.iter
    (fun (s, stop) -> err "T-LEX-62" s E001 (sp (1, 1) (1, stop)))
    [
      ("\xFF", 2);
      ("\xC0\x80", 2);
      ("\xE2\x82", 3);
      ("\xED\xA0\x80", 2);
      ("\xF4\x90\x80\x80", 2);
    ]

let t_lex_63 () =
  err "T-LEX-63 string" "\"\xFF\"" E001 (sp (1, 2) (1, 3));
  err "T-LEX-63 comentário" "-- \xFF\n" E001 (sp (1, 4) (1, 5))

let t_lex_64 () = err "T-LEX-64" "/- \xFF" E001 (sp (1, 4) (1, 5))

let t_lex_65 () =
  err ~message:"invalid UTF-8 byte sequence" "T-LEX-65" "\xFF" E001
    (sp (1, 1) (1, 2))

let t_lex_66 () =
  toks "T-LEX-66 BOM x" "\xEF\xBB\xBFx" (x_at (1, 1));
  toks "T-LEX-66 só BOM" "\xEF\xBB\xBF" [ (EOF, sp (1, 1) (1, 1)) ]

let t_lex_67 () = err "T-LEX-67" "x\xEF\xBB\xBF" E001 (sp (1, 2) (1, 5))

let t_lex_68 () =
  toks "T-LEX-68 string" "\"\xEF\xBB\xBF\"" (alone (STRING "\xEF\xBB\xBF") 5);
  toks "T-LEX-68 comentário" "-- \xEF\xBB\xBF\n" [ (EOF, sp (2, 1) (2, 1)) ]

let t_lex_69 () =
  toks "T-LEX-69 x CRLF y" "x\r\ny"
    [
      (LIDENT "x", sp (1, 1) (1, 2));
      (LIDENT "y", sp (2, 1) (2, 2));
      (EOF, sp (2, 2) (2, 2));
    ];
  toks "T-LEX-69 x CRLF" "x\r\n"
    [ (LIDENT "x", sp (1, 1) (1, 2)); (EOF, sp (2, 1) (2, 1)) ];
  toks "T-LEX-69 comentário CRLF" "-- c\r\nx" (x_at (2, 1));
  List.iter
    (fun (name, s, c) -> err ("T-LEX-69 " ^ name) s E001 (sp (1, c) (1, c + 1)))
    [
      ("CR isolado", "x\ry", 2);
      ("FF", "x\x0Cy", 2);
      ("NUL", "x\x00y", 2);
      ("CR em string", "\"a\rb\"", 3);
      ("FF em comentário", "-- a\x0Cb\n", 5);
    ]

let t_lex_70 () =
  List.iter
    (fun s -> err ("T-LEX-70 " ^ s) s E001 (sp (1, 1) (1, 2)))
    [ "="; "#"; "$"; ";"; "'"; "`"; "~"; "^"; "?"; "&"; "\\" ]

(* B.7 Limites de UTF-8, detecção e robustez (DT-081, DT-082) *)

let t_lex_75 () =
  List.iter
    (fun c ->
      let s = "\"" ^ c ^ "\"" in
      toks "T-LEX-75" s (alone (STRING c) (String.length s)))
    [
      "\xC2\xA0";
      "\xDF\xBF";
      "\xE0\xA0\x80";
      "\xED\x9F\xBF";
      "\xEE\x80\x80";
      "\xEF\xBF\xBF";
      "\xF0\x90\x80\x80";
      "\xF4\x8F\xBF\xBF";
    ]

let t_lex_76 () =
  List.iter
    (fun (s, stop) -> err "T-LEX-76" s E001 (sp (1, 1) (1, stop)))
    [
      ("\xC1\x80", 2);
      ("\xE0\x9F\x80", 2);
      ("\xF0\x8F\x80\x80", 2);
      ("\xF5", 2);
      ("\x80", 2);
      ("\xBF", 2);
      ("\xF0\x90\x80x", 4);
      ("\xE2\x82x", 3);
    ]

let t_lex_77 () =
  toks "T-LEX-77 string" "\"\xF0\x9F\x98\x80\" x"
    [
      (STRING "\xF0\x9F\x98\x80", sp (1, 1) (1, 7));
      (LIDENT "x", sp (1, 8) (1, 9));
      (EOF, sp (1, 9) (1, 9));
    ];
  err "T-LEX-77 fora" "\xF0\x9F\x98\x80" E001 (sp (1, 1) (1, 5))

let t_lex_78 () =
  err ~message:(invalid_num "5t") "T-LEX-78" "5t\xC3\xA9" E004
    (sp (1, 1) (1, 3))

let t_lex_79 () =
  let n = 1048576 in
  let a = String.make n 'a' in
  toks "T-LEX-79 string" ("\"" ^ a ^ "\"") (alone (STRING a) (n + 2));
  toks "T-LEX-79 bloco" ("/-" ^ a ^ "-/x") (x_at (1, n + 5));
  toks "T-LEX-79 linha" ("--" ^ a ^ "\nx") (x_at (2, 1));
  toks "T-LEX-79 linhas" ("/-" ^ String.make n '\n' ^ "-/x") (x_at (n + 1, 3))

let t_lex_80 () =
  List.iter
    (fun (s, c, stop, u) ->
      err ~message:("invalid character " ^ u) ("T-LEX-80 " ^ u) s E001
        (sp (1, c) (1, stop)))
    [
      ("x\x00y", 2, 3, "U+0000");
      ("x\x1B", 2, 3, "U+001B");
      ("x\xEF\xBB\xBF", 2, 5, "U+FEFF");
      ("x\xE2\x80\x8B", 2, 5, "U+200B");
    ];
  err ~message:"invalid escape sequence: '\\' followed by U+200B"
    "T-LEX-80 E005" "\"\\\xE2\x80\x8B\"" E005
    (sp (1, 2) (1, 6))

let t_lex_81 () =
  err "T-LEX-81 string" "\"\xE2\x82" E001 (sp (1, 2) (1, 4));
  err "T-LEX-81 bloco" "/- \xE2\x82" E001 (sp (1, 4) (1, 6))

(* B.8 Contrato do outcome e grafia dos tokens (DT-084) *)

let t_lex_82 () =
  let check name s expected code span =
    let o = Lexer.tokenize ~file s in
    Alcotest.check (Alcotest.list tok_t) (name ^ " tokens") expected
      (List.map (fun l -> (l.Lexer.tok, Lexer.span l)) o.tokens);
    match o.error with
    | Some d ->
        Alcotest.(check string)
          (name ^ " código") (Code.to_string code) (Code.to_string d.code);
        Alcotest.check span_t (name ^ " span") span d.span
    | None -> Alcotest.failf "%s: esperava %s" name (Code.to_string code)
  in
  check "T-LEX-82 x é" "x é"
    [ (LIDENT "x", sp (1, 1) (1, 2)) ]
    E001
    (sp (1, 3) (1, 5));
  check "T-LEX-82 a b string" "a\nb \"c"
    [ (LIDENT "a", sp (1, 1) (1, 2)); (LIDENT "b", sp (2, 1) (2, 2)) ]
    E002
    (sp (2, 3) (2, 5))

let t_lex_83 () =
  let fixed = keywords @ symbols @ [ ("_", UNDERSCORE) ] in
  Alcotest.(check int) "T-LEX-83 são 45" 45 (List.length fixed);
  List.iter
    (fun (s, t) ->
      Alcotest.(check string) ("T-LEX-83 grafia " ^ s) s (Lexer.to_string t);
      toks
        ("T-LEX-83 ida e volta " ^ s)
        (Lexer.to_string t)
        (alone t (String.length s)))
    fixed

let () =
  let tc name f = Alcotest.test_case name `Quick f in
  Alcotest.run "Lexer"
    [
      ( "tokens",
        [
          tc "T-LEX-01 palavras-chave" t_lex_01;
          tc "T-LEX-02 não são palavras-chave" t_lex_02;
          tc "T-LEX-03 UIDENT" t_lex_03;
          tc "T-LEX-04 LIDENT" t_lex_04;
          tc "T-LEX-05 _" t_lex_05;
          tc "T-LEX-06 símbolos" t_lex_06;
          tc "T-LEX-07 @ isolado" t_lex_07;
          tc "T-LEX-08 endereço" t_lex_08;
          tc "T-LEX-09 endereço curto" t_lex_09;
        ] );
      ( "token mais longo e espaços",
        [
          tc "T-LEX-10 --" t_lex_10;
          tc "T-LEX-11 /-" t_lex_11;
          tc "T-LEX-12 |||" t_lex_12;
          tc "T-LEX-13 :=" t_lex_13;
          tc "T-LEX-14 pares" t_lex_14;
          tc "T-LEX-15 -/" t_lex_15;
          tc "T-LEX-16 vazio" t_lex_16;
          tc "T-LEX-17 espaços" t_lex_17;
          tc "T-LEX-18 colunas em bytes" t_lex_18;
        ] );
      ( "comentários",
        [
          tc "T-LEX-20" t_lex_20;
          tc "T-LEX-21" t_lex_21;
          tc "T-LEX-22" t_lex_22;
          tc "T-LEX-23" t_lex_23;
          tc "T-LEX-24" t_lex_24;
          tc "T-LEX-25" t_lex_25;
          tc "T-LEX-26" t_lex_26;
          tc "T-LEX-27 E003" t_lex_27;
          tc "T-LEX-28 E003" t_lex_28;
          tc "T-LEX-29 mensagem do E003" t_lex_29;
        ] );
      ( "literais numéricos",
        [
          tc "T-LEX-30" t_lex_30;
          tc "T-LEX-31 precisão arbitrária" t_lex_31;
          tc "T-LEX-32" t_lex_32;
          tc "T-LEX-33 tez" t_lex_33;
          tc "T-LEX-34 maior tez" t_lex_34;
          tc "T-LEX-35" t_lex_35;
          tc "T-LEX-36 sufixo com espaço" t_lex_36;
          tc "T-LEX-37 E004" t_lex_37;
          tc "T-LEX-38 E004" t_lex_38;
          tc "T-LEX-39 estouro" t_lex_39;
          tc "T-LEX-40 estouro" t_lex_40;
          tc "T-LEX-41 mensagem do estouro" t_lex_41;
          tc "T-LEX-42 separadores e sufixos" t_lex_42;
          tc "T-LEX-43 prioridade da mensagem" t_lex_43;
        ] );
      ( "strings e escapes",
        [
          tc "T-LEX-50" t_lex_50;
          tc "T-LEX-51" t_lex_51;
          tc "T-LEX-52" t_lex_52;
          tc "T-LEX-53" t_lex_53;
          tc "T-LEX-54 E005" t_lex_54;
          tc "T-LEX-55 E005" t_lex_55;
          tc "T-LEX-56 primeiro detectado" t_lex_56;
          tc "T-LEX-57 E002" t_lex_57;
          tc "T-LEX-58 mensagem do E002" t_lex_58;
          tc "T-LEX-59 quebras e bordas" t_lex_59;
        ] );
      ( "caracteres inválidos, UTF-8 e BOM",
        [
          tc "T-LEX-60" t_lex_60;
          tc "T-LEX-61 para no primeiro" t_lex_61;
          tc "T-LEX-62 subparte máxima" t_lex_62;
          tc "T-LEX-63" t_lex_63;
          tc "T-LEX-64 E001 antes do E003" t_lex_64;
          tc "T-LEX-65 mensagem" t_lex_65;
          tc "T-LEX-66 BOM inicial" t_lex_66;
          tc "T-LEX-67 BOM fora do início" t_lex_67;
          tc "T-LEX-68 U+FEFF em strings e comentários" t_lex_68;
          tc "T-LEX-69 CRLF e controles" t_lex_69;
          tc "T-LEX-70 ASCII sem token" t_lex_70;
        ] );
      ( "limites, detecção e robustez",
        [
          tc "T-LEX-75 UTF-8 válido" t_lex_75;
          tc "T-LEX-76 UTF-8 inválido" t_lex_76;
          tc "T-LEX-77 emoji" t_lex_77;
          tc "T-LEX-78 E004 antes do E001" t_lex_78;
          tc "T-LEX-79 entradas longas" t_lex_79;
          tc "T-LEX-80 não imprimíveis" t_lex_80;
          tc "T-LEX-81 desempate" t_lex_81;
        ] );
      ( "contrato do outcome e grafia",
        [
          tc "T-LEX-82 tokens antes do erro" t_lex_82;
          tc "T-LEX-83 ida e volta do to_string" t_lex_83;
        ] );
    ]
