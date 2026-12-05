(* Casos da JC-M1-006 de specs/M1-testes.md, versão 1.7 (DT-086, DT-088):
   006a: C.1, C.2, C.3, T-PAR-68, C.5, C.6 sem o T-PAR-84, C.7, C.8, T-PAR-90
   e 91 (73 casos); 006b: C.4 sem o T-PAR-68 e T-PAR-84 (10 casos). Os casos
   D são transcritos com o valor proposto na especificação, na ficha ou no
   parse.mli.

   As árvores são comparadas por uma impressora local, na notação abreviada
   da especificação: [Add(a, b)] para [Binop], o nome para [Var], o valor para
   [Lit] ([5], [Tez 5000000], ["s"], [@abc], [true]), [Ctor(C, [args])],
   [Match(e, [padrão => corpo; ...])], [Let(x, None, e1, e2)]. *)

open Ast

let file = "t.jus"

let sp ?(file = file) (l1, c1) (l2, c2) =
  {
    Loc.file;
    start = { Loc.line = l1; col = c1 };
    stop = { Loc.line = l2; col = c2 };
  }

let pp_span fmt (x : Loc.span) =
  Format.fprintf fmt "%s[%d:%d-%d:%d]" x.file x.start.line x.start.col
    x.stop.line x.stop.col

let span_t = Alcotest.testable pp_span ( = )

(* Impressora das árvores *)

let list f l = "[" ^ String.concat "; " (List.map f l) ^ "]"

let rec show_ty t =
  match t.tdesc with
  | TName { name; args = [] } -> name.name
  | TName { name; args } ->
      name.name ^ "[" ^ String.concat ", " (List.map show_ty args) ^ "]"

let binop_name = function
  | Add -> "Add"
  | Sub -> "Sub"
  | Mul -> "Mul"
  | Div -> "Div"
  | Mod -> "Mod"
  | Eq -> "Eq"
  | Neq -> "Neq"
  | Lt -> "Lt"
  | Le -> "Le"
  | Gt -> "Gt"
  | Ge -> "Ge"
  | And -> "And"
  | Or -> "Or"

let show_lit = function
  | LBool b -> string_of_bool b
  | LNat z -> Z.to_string z
  | LTez z -> "Tez " ^ Z.to_string z
  | LString s -> Printf.sprintf "%S" s
  | LAddress a -> "@" ^ a

let rec show e =
  match e.edesc with
  | Lit l -> show_lit l
  | Var x -> x.name
  | Call { name; args } ->
      Printf.sprintf "Call(%s, %s)" name.name (list show args)
  | ModCall { modname; name; args } ->
      Printf.sprintf "ModCall(%s, %s, %s)" modname.name name.name
        (list show args)
  | Ctor { name; args } ->
      Printf.sprintf "Ctor(%s, %s)" name.name (list show args)
  | Field { record; name } ->
      Printf.sprintf "Field(%s, %s)" (show record) name.name
  | RecordLit fields -> Printf.sprintf "RecordLit(%s)" (list show_init fields)
  | RecordUpdate { record; fields } ->
      Printf.sprintf "RecordUpdate(%s, %s)" (show record)
        (list show_init fields)
  | ListLit es -> "ListLit " ^ list show es
  | Annot { value; ty } ->
      Printf.sprintf "Annot(%s, %s)" (show value) (show_ty ty)
  | Let { name; ty; bound; body } ->
      Printf.sprintf "Let(%s, %s, %s, %s)" name.name
        (match ty with None -> "None" | Some t -> "Some " ^ show_ty t)
        (show bound) (show body)
  | If { cond; then_branch; else_branch } ->
      Printf.sprintf "If(%s, %s, %s)" (show cond) (show then_branch)
        (show else_branch)
  | Match { scrutinee; arms; _ } ->
      Printf.sprintf "Match(%s, %s)" (show scrutinee) (list show_arm arms)
  | Binop { op; left; right } ->
      Printf.sprintf "%s(%s, %s)" (binop_name op) (show left) (show right)
  | Not e -> Printf.sprintf "Not(%s)" (show e)

and show_init (fi : field_init) = fi.field.name ^ ", " ^ show fi.value
and show_arm a = show_pat a.pat ^ " => " ^ show a.body

and show_pat = function
  | PWild _ -> "PWild"
  | PCtor { name; subpats } ->
      Printf.sprintf "PCtor(%s, %s)" name.name (list show_sub subpats)

and show_sub = function SWild _ -> "SWild" | SVar x -> "SVar " ^ x.name

let show_field f = f.fname.name ^ " : " ^ show_ty f.fty
let show_param p = p.pname.name ^ " : " ^ show_ty p.pty

let show_ctor c =
  match c.cfields with
  | [] -> c.cname.name
  | fs -> c.cname.name ^ "(" ^ String.concat ", " (List.map show_field fs) ^ ")"

let show_spec s =
  (match s.kind with `Requires -> "requires " | `Ensures -> "ensures ")
  ^ show s.cond

let params ps = String.concat ", " (List.map show_param ps)

let show_decl = function
  | Struct { name; fields; _ } ->
      Printf.sprintf "Struct %s %s" name.name (list show_field fields)
  | Inductive { name; ctors; _ } ->
      Printf.sprintf "Inductive %s %s" name.name (list show_ctor ctors)
  | Def { name; params = ps; ret; specs; body; _ } ->
      Printf.sprintf "Def %s(%s) : %s %s := %s" name.name (params ps)
        (show_ty ret) (list show_spec specs) (show body)
  | Entry { name; params = ps; specs; body; _ } ->
      Printf.sprintf "Entry %s(%s) %s := %s" name.name (params ps)
        (list show_spec specs) (show body)

let decl_span = function
  | Struct { span; _ }
  | Inductive { span; _ }
  | Def { span; _ }
  | Entry { span; _ } ->
      span

(* Auxiliares *)

let describe (d : Diagnostic.t) =
  Format.asprintf "%s %a %S" (Code.to_string d.code) pp_span d.span d.message

let parse s = Parse.parse_program ~file s

let one name = function
  | [ d ] -> d
  | ds -> Alcotest.failf "%s: %d diagnósticos, e não 1" name (List.length ds)

let ok name s =
  match parse s with
  | Ok p -> p
  | Error ds ->
      Alcotest.failf "%s: esperava Ok, veio %s" name (describe (one name ds))

let err name s =
  match parse s with
  | Error ds -> one name ds
  | Ok _ -> Alcotest.failf "%s: esperava um erro" name

let check_diag ?message name (d : Diagnostic.t) code span =
  Alcotest.(check string)
    (name ^ " código") (Code.to_string code) (Code.to_string d.code);
  Alcotest.check span_t (name ^ " span") span d.span;
  Option.iter
    (fun m -> Alcotest.(check string) (name ^ " mensagem") m d.message)
    message

let check_err ?message name s code span =
  check_diag ?message name (err name s) code span

(* E(e): o corpo de [def f() : Nat :=], com [e] começando em 3:1. *)
let src_e e = "contract C\ndef f() : Nat :=\n" ^ e ^ "\n"

let expr name e =
  match (ok name (src_e e)).decls with
  | [ Def { body; _ } ] -> body
  | _ -> Alcotest.failf "%s: esperava um único def" name

let check_expr name e expected =
  Alcotest.(check string) name expected (show (expr name e))

let decls name s = List.map show_decl (ok name s).decls

(* Os esperados do E101, pelo texto depois de "expected one of: ". *)
let expected_of name (d : Diagnostic.t) =
  let key = "expected one of: " in
  let m = d.message in
  let n = String.length key in
  let rec find i =
    if i + n > String.length m then
      Alcotest.failf "%s: mensagem sem esperados: %S" name m
    else if String.sub m i n = key then
      String.sub m (i + n) (String.length m - i - n)
    else find (i + 1)
  in
  String.split_on_char ',' (find 0) |> List.map String.trim

let strings = Alcotest.(list string)

(* C.1 Programa e declarações *)

let t_par_01 () =
  let p = ok "T-PAR-01" "contract C" in
  Alcotest.(check string) "T-PAR-01 nome" "C" p.contract.name;
  Alcotest.check span_t "T-PAR-01 span" (sp (1, 10) (1, 11)) p.contract.span;
  Alcotest.(check int) "T-PAR-01 decls" 0 (List.length p.decls)

let t_par_02 () =
  let s = "contract C\nstructure S where end\n" in
  let p = ok "T-PAR-02" s in
  Alcotest.check strings "T-PAR-02" [ "Struct S []" ]
    (List.map show_decl p.decls);
  Alcotest.check span_t "T-PAR-02 span"
    (sp (2, 1) (2, 22))
    (decl_span (List.hd p.decls))

let t_par_03 () =
  let s =
    "contract C\nstructure S where\n  a : Nat\n  b : List[Address]\nend\n"
  in
  let p = ok "T-PAR-03" s in
  Alcotest.check strings "T-PAR-03"
    [ "Struct S [a : Nat; b : List[Address]]" ]
    (List.map show_decl p.decls);
  match p.decls with
  | [ Struct { fields = [ _; b ]; _ } ] -> (
      Alcotest.check span_t "T-PAR-03 tipo" (sp (4, 7) (4, 20)) b.fty.tspan;
      match b.fty.tdesc with
      | TName { args = [ a ]; _ } ->
          Alcotest.check span_t "T-PAR-03 argumento"
            (sp (4, 12) (4, 19))
            a.tspan
      | _ -> Alcotest.fail "T-PAR-03: argumento")
  | _ -> Alcotest.fail "T-PAR-03: forma"

let t_par_04 () =
  Alcotest.check strings "T-PAR-04"
    [ "Inductive T [A; B(x : Nat, y : Map[Address, Bool])]" ]
    (decls "T-PAR-04"
       "contract C\n\
        inductive T where\n\
       \  | A\n\
       \  | B(x : Nat, y : Map[Address, Bool])\n\
        end\n")

let t_par_05 () =
  check_err "T-PAR-05" "contract C\ninductive T where end\n" E101
    (sp (2, 19) (2, 22))

let t_par_06 () =
  let s =
    "contract C\n\
     def f(a : Nat, b : Nat) : Nat\n\
    \  requires a > 0\n\
    \  ensures result >= a\n\
    \  requires b > 0\n\
     := a + b\n"
  in
  let p = ok "T-PAR-06" s in
  Alcotest.check strings "T-PAR-06"
    [
      "Def f(a : Nat, b : Nat) : Nat [requires Gt(a, 0); ensures Ge(result, \
       a); requires Gt(b, 0)] := Add(a, b)";
    ]
    (List.map show_decl p.decls);
  match p.decls with
  | [ Def { specs; _ } ] ->
      Alcotest.(check (list span_t))
        "T-PAR-06 spans das cláusulas"
        [ sp (3, 3) (3, 17); sp (4, 3) (4, 22); sp (5, 3) (5, 17) ]
        (List.map (fun s -> s.sspan) specs)
  | _ -> Alcotest.fail "T-PAR-06: forma"

let t_par_07 () =
  Alcotest.check strings "T-PAR-07" [ "Entry e() [] := 1" ]
    (decls "T-PAR-07" "contract C\nentry e() := 1\n")

let t_par_08 () =
  check_err "T-PAR-08" "contract C\nentry e() : Nat := 1\n" E101
    (sp (2, 11) (2, 12))

let t_par_09 () =
  check_err "T-PAR-09" "contract C\ndef f() := 1\n" E101 (sp (2, 9) (2, 11))

let t_par_10 () =
  check_err "T-PAR-10" "contract C\ndef f(a : Nat,) : Nat := a\n" E101
    (sp (2, 15) (2, 16))

let t_par_11 () =
  check_err "T-PAR-11" "contract C\ndef f(x Nat) : Nat := x\n" E101
    (sp (2, 9) (2, 12))

let t_par_12 () =
  Alcotest.check strings "T-PAR-12"
    [ "Entry e() [] := 1"; "Struct Storage []"; "Def f() : Nat [] := 2" ]
    (decls "T-PAR-12"
       "contract C\n\
        entry e() := 1\n\
        structure Storage where end\n\
        def f() : Nat := 2\n")

let t_par_13 () =
  Alcotest.check strings "T-PAR-13"
    [ "Def f(x : Nat) : Nat [requires Let(y, None, 1, Gt(y, 0))] := x" ]
    (decls "T-PAR-13"
       "contract C\n\
        def f(x : Nat) : Nat\n\
       \  requires let y := 1 in y > 0\n\
        := x\n")

let t_par_14 () =
  Alcotest.check strings "T-PAR-14"
    [ "Def f() : Nat [] := 1"; "Def g() : Nat [] := 2" ]
    (decls "T-PAR-14" "contract C\ndef f() : Nat := 1\ndef g() : Nat := 2\n")

(* C.2 Expressões *)

let exprs name cases =
  List.iter (fun (e, t) -> check_expr (name ^ " " ^ e) e t) cases

let t_par_20 () = exprs "T-PAR-20" [ ("a || b && c", "Or(a, And(b, c))") ]
let t_par_21 () = exprs "T-PAR-21" [ ("a && b == c", "And(a, Eq(b, c))") ]
let t_par_22 () = exprs "T-PAR-22" [ ("a == b + c", "Eq(a, Add(b, c))") ]
let t_par_23 () = exprs "T-PAR-23" [ ("a + b * c", "Add(a, Mul(b, c))") ]

let t_par_24 () =
  exprs "T-PAR-24"
    [ ("a - b - c", "Sub(Sub(a, b), c)"); ("a / b % c", "Mod(Div(a, b), c)") ]

let t_par_25 () =
  exprs "T-PAR-25"
    [
      ("!a.b", "Not(Field(a, b))");
      ("!a == b", "Eq(Not(a), b)");
      ("!!a", "Not(Not(a))");
    ]

let t_par_26 () =
  exprs "T-PAR-26"
    [
      ("a.b.c", "Field(Field(a, b), c)");
      ("f(x).y", "Field(Call(f, [x]), y)");
      ("1.foo", "Field(1, foo)");
    ]

let t_par_27 () =
  check_err "T-PAR-27" (src_e "a < b < c") E101 (sp (3, 7) (3, 8))

let t_par_28 () =
  check_err "T-PAR-28 ==" (src_e "a == b == c") E101 (sp (3, 8) (3, 10));
  check_err "T-PAR-28 <" (src_e "a < b == c") E101 (sp (3, 7) (3, 9))

let t_par_29 () =
  exprs "T-PAR-29" [ ("if c then a else b + 1", "If(c, a, Add(b, 1))") ]

let t_par_30 () =
  let d = err "T-PAR-30" (src_e "if c then a") in
  check_diag "T-PAR-30" d E101 (sp (4, 1) (4, 1));
  Alcotest.(check bool)
    "T-PAR-30 'else' esperado" true
    (List.mem "'else'" (expected_of "T-PAR-30" d))

let t_par_31 () =
  check_err "T-PAR-31 sem parênteses"
    (src_e "a + if c then 1 else 2")
    E101
    (sp (3, 5) (3, 7));
  exprs "T-PAR-31" [ ("a + (if c then 1 else 2)", "Add(a, If(c, 1, 2))") ]

let t_par_32 () =
  exprs "T-PAR-32"
    [
      ("let x := 1 in x + 1", "Let(x, None, 1, Add(x, 1))");
      ("let x : Nat := 1 in x", "Let(x, Some Nat, 1, x)");
      ("let x := 1 in let y := 2 in x", "Let(x, None, 1, Let(y, None, 2, x))");
    ]

let t_par_33 () =
  exprs "T-PAR-33"
    [
      ( "match s with | A => 1 | B(x, _) => x | _ => 0 end",
        "Match(s, [PCtor(A, []) => 1; PCtor(B, [SVar x; SWild]) => x; PWild => \
         0])" );
    ]

let t_par_34 () =
  exprs "T-PAR-34"
    [
      ( "match s with | A => let x := 1 in x | B => if c then 1 else 2 end",
        "Match(s, [PCtor(A, []) => Let(x, None, 1, x); PCtor(B, []) => If(c, \
         1, 2)])" );
    ]

let t_par_35 () =
  exprs "T-PAR-35"
    [
      ( "match a with | A => match b with | B => 1 end | C => 2 end",
        "Match(a, [PCtor(A, []) => Match(b, [PCtor(B, []) => 1]); PCtor(C, []) \
         => 2])" );
    ]

let t_par_36 () =
  check_err "T-PAR-36" (src_e "match a with end") E101 (sp (3, 14) (3, 17))

let t_par_37 () =
  exprs "T-PAR-37"
    [
      ("f()", "Call(f, [])");
      ("f(a, b)", "Call(f, [a; b])");
      ("f (x)", "Call(f, [x])");
    ]

let t_par_38 () =
  exprs "T-PAR-38"
    [
      ("List.length(xs)", "ModCall(List, length, [xs])");
      ("Map.put(m, k, true)", "ModCall(Map, put, [m; k; true])");
      ("List.empty()", "ModCall(List, empty, [])");
    ]

let t_par_39 () =
  exprs "T-PAR-39"
    [
      ("Locked", "Ctor(Locked, [])");
      ("Some(x)", "Ctor(Some, [x])");
      ("Pair(a, b)", "Ctor(Pair, [a; b])");
    ]

let check_fix name s err_span edit_span =
  let d = err name s in
  check_diag name d E101 err_span;
  match d.fixes with
  | [ { Diagnostic.description; edits = [ { Diagnostic.span; text } ] } ] ->
      Alcotest.(check string)
        (name ^ " descrição") "remove the empty parentheses" description;
      Alcotest.check span_t (name ^ " edição") edit_span span;
      Alcotest.(check string) (name ^ " texto") "" text
  | _ -> Alcotest.failf "%s: esperava uma correção com uma edição" name

let t_par_40 () =
  check_fix "T-PAR-40 (a)" (src_e "Claimed()")
    (sp (3, 9) (3, 10))
    (sp (3, 8) (3, 10));
  check_fix "T-PAR-40 (b)"
    (src_e "match s with | Claimed() => 1 end")
    (sp (3, 24) (3, 25))
    (sp (3, 23) (3, 25));
  check_fix "T-PAR-40 (c)" "contract C\ninductive T where\n  | A()\nend\n"
    (sp (3, 7) (3, 8))
    (sp (3, 6) (3, 8));
  check_fix "T-PAR-40 (d)" (src_e "Some()")
    (sp (3, 6) (3, 7))
    (sp (3, 5) (3, 7));
  check_fix "T-PAR-40 (e)" (src_e "Claimed( )")
    (sp (3, 10) (3, 11))
    (sp (3, 8) (3, 11))

let t_par_41 () =
  let d = err "T-PAR-41 State.x" (src_e "State.x") in
  check_diag "T-PAR-41 State.x" d E101 (sp (4, 1) (4, 1));
  Alcotest.check strings "T-PAR-41 esperados" [ "'('" ]
    (expected_of "T-PAR-41" d);
  exprs "T-PAR-41"
    [
      ("Some(x).f", "Field(Ctor(Some, [x]), f)");
      ("(Locked).f", "Field(Ctor(Locked, []), f)");
    ]

let t_par_42 () =
  exprs "T-PAR-42" [ ("{ a := 1, b := 2 }", "RecordLit([a, 1; b, 2])") ];
  check_err "T-PAR-42 vírgula" (src_e "{ a := 1, }") E101 (sp (3, 11) (3, 12))

let t_par_43 () =
  exprs "T-PAR-43" [ ("{}", "RecordLit([])"); ("{ }", "RecordLit([])") ]

let t_par_44 () =
  exprs "T-PAR-44"
    [
      ("{ s with a := 1 }", "RecordUpdate(s, [a, 1])");
      ("{ f(x) with a := 1 }", "RecordUpdate(Call(f, [x]), [a, 1])");
    ];
  check_err "T-PAR-44 with vazio" (src_e "{ s with }") E101 (sp (3, 10) (3, 11));
  check_err "T-PAR-44 { a }" (src_e "{ a }") E101 (sp (3, 5) (3, 6))

let t_par_45 () =
  exprs "T-PAR-45"
    [
      ("[]", "ListLit []");
      ("[1, 2]", "ListLit [1; 2]");
      ("[[1]]", "ListLit [ListLit [1]]");
    ]

let t_par_46 () =
  exprs "T-PAR-46"
    [
      ("(x : Nat)", "Annot(x, Nat)");
      ("([] : List[Nat])", "Annot(ListLit [], List[Nat])");
      ("(x : Map[Address, List[Nat]])", "Annot(x, Map[Address, List[Nat]])");
    ]

let t_par_47 () =
  let e = expr "T-PAR-47" "(a + b) * c" in
  Alcotest.(check string) "T-PAR-47" "Mul(Add(a, b), c)" (show e);
  match e.edesc with
  | Binop { left; _ } ->
      Alcotest.check span_t "T-PAR-47 span com parênteses"
        (sp (3, 1) (3, 8))
        left.espan
  | _ -> Alcotest.fail "T-PAR-47: forma"

let t_par_48 () =
  exprs "T-PAR-48"
    [
      ("true", "true");
      ("false", "false");
      ("5", "5");
      ("5tz", "Tez 5000000");
      ("\"s\"", "\"s\"");
      ("@abc", "@abc");
    ]

let t_par_49 () =
  check_err "T-PAR-49 x(y)(z)" (src_e "x(y)(z)") E101 (sp (3, 5) (3, 6));
  check_err "T-PAR-49 s.f(x)" (src_e "s.f(x)") E101 (sp (3, 4) (3, 5));
  check_err "T-PAR-49 -1" (src_e "-1") E101 (sp (3, 1) (3, 2))

let t_par_50 () =
  check_err "T-PAR-50 let" (src_e "let _ := 1 in 2") E101 (sp (3, 5) (3, 6));
  check_err "T-PAR-50 parâmetro" "contract C\ndef f(_ : Nat) : Nat := 1\n" E101
    (sp (2, 7) (2, 8))

(* C.3 Mensagens do E101 *)

let t_par_51 () =
  check_err ~message:"unexpected 'then'; expected one of: expression" "T-PAR-51"
    (src_e "if then 1 else 2") E101
    (sp (3, 4) (3, 8))

let t_par_52 () =
  check_err ~message:"unexpected end of file; expected one of: expression"
    "T-PAR-52" "contract C\nentry e() :=\n" E101
    (sp (3, 1) (3, 1))

let t_par_53 () =
  (* O conjunto congelado na especificação, na ordem alfabética do texto
     exibido (plano 5.2). Divergência é parada para revisão. *)
  let d = err "T-PAR-53" (src_e "a < b < c") in
  Alcotest.check strings "T-PAR-53"
    [
      "'%'";
      "'&&'";
      "'('";
      "'*'";
      "'+'";
      "'-'";
      "'.'";
      "'/'";
      "'def'";
      "'entry'";
      "'inductive'";
      "'structure'";
      "'||'";
      "end of file";
    ]
    (expected_of "T-PAR-53" d)

let t_par_54 () =
  check_err ~message:"unexpected 'Nat'; expected one of: ':'" "T-PAR-54"
    "contract C\ndef f(x Nat) : Nat := x\n" E101
    (sp (2, 9) (2, 12))

let t_par_55 () =
  (* As listas usadas para agrupar são iguais aos conjuntos de início: a
     mensagem mostra só a categoria se e só se a lista da categoria é igual ao
     conjunto aceito (se faltasse um token, ele apareceria ao lado; se
     sobrasse, a categoria não seria usada). *)
  Alcotest.check strings "T-PAR-55 expression (depois de if)" [ "expression" ]
    (expected_of "T-PAR-55" (err "T-PAR-55 if" (src_e "if")));
  Alcotest.check strings "T-PAR-55 pattern (depois de | num match)"
    [ "pattern" ]
    (expected_of "T-PAR-55" (err "T-PAR-55 match" (src_e "match s with |")))

let t_par_76 () =
  List.iter
    (fun (name, s) ->
      Alcotest.check strings ("T-PAR-76 " ^ name) [ "uppercase identifier" ]
        (expected_of name (err name s)))
    [
      ("contract c", "contract c\n");
      ("construtor", "contract C\ninductive T where | a end\n");
      ("tipo", src_e "let x : y := 1 in x");
    ]

let t_par_68 () =
  let d1 = err "T-PAR-68 c" "contract c\n" in
  check_diag "T-PAR-68 c" d1 E101 (sp (1, 10) (1, 11));
  let d2 = err "T-PAR-68 sem nome" "contract\n" in
  check_diag "T-PAR-68 sem nome" d2 E101 (sp (2, 1) (2, 1));
  Alcotest.check strings "T-PAR-68 esperados" [ "uppercase identifier" ]
    (expected_of "T-PAR-68" d2)

(* C.5 Primeiro erro e parada *)

let t_par_70 () =
  check_err "T-PAR-70" "contract C\nentry e() := 5tez\n" E004
    (sp (2, 14) (2, 18))

let t_par_71 () =
  check_err "T-PAR-71" "contract C\nentry e() := ) é\n" E101
    (sp (2, 14) (2, 15))

let t_par_72 () =
  check_err "T-PAR-72" "contract C\nentry e() := let é\n" E001
    (sp (2, 18) (2, 20))

let t_par_73 () =
  match parse "contract C\nentry e() := )\nentry f() := )\n" with
  | Error [ d ] -> check_diag "T-PAR-73" d E101 (sp (2, 14) (2, 15))
  | Error ds -> Alcotest.failf "T-PAR-73: %d diagnósticos" (List.length ds)
  | Ok _ -> Alcotest.fail "T-PAR-73: esperava erro"

let t_par_74 () = check_err "T-PAR-74" "é\n" E001 (sp (1, 1) (1, 3))

(* C.6 Definição como oráculo *)

let definition = "../../docs/juscore-language-definition.md"

let blocks =
  lazy
    (let lines =
       String.split_on_char '\n'
         (In_channel.with_open_text definition In_channel.input_all)
     in
     let rec scan acc cur = function
       | [] -> List.rev acc
       | l :: rest -> (
           match cur with
           | None -> scan acc (if l = "```jus" then Some [] else None) rest
           | Some ls ->
               if l = "```" then scan (List.rev ls :: acc) None rest
               else scan acc (Some (l :: ls)) rest)
     in
     scan [] None lines)

let text ls = String.concat "" (List.map (fun l -> l ^ "\n") ls)
let block i = List.nth (Lazy.force blocks) i

let t_par_60 () =
  Alcotest.(check (list int))
    "T-PAR-60" [ 24; 32; 55; 32 ]
    (List.map List.length (Lazy.force blocks))

let t_par_61 () =
  List.iteri
    (fun i b -> ignore (ok (Printf.sprintf "T-PAR-61 bloco %d" i) (text b)))
    (Lazy.force blocks)

let entry_named name p =
  match
    List.find_map
      (function
        | Entry { name = n; specs; body; _ } when n.name = name ->
            Some (specs, body)
        | _ -> None)
      p.decls
  with
  | Some x -> x
  | None -> Alcotest.failf "entry %s não encontrado" name

let t_par_62 () =
  let p = ok "T-PAR-62" (text (block 2)) in
  let _, body = entry_named "cancel" p in
  (match body.edesc with
  | Match { header; _ } ->
      Alcotest.check span_t "T-PAR-62 cabeçalho" (sp (43, 3) (43, 27)) header;
      Alcotest.(check (pair int int))
        "T-PAR-62 início do match" (43, 3)
        (body.espan.start.line, body.espan.start.col)
  | _ -> Alcotest.fail "T-PAR-62: o corpo de cancel não é um match");
  match
    List.find_map
      (function Inductive { name; _ } -> Some name | _ -> None)
      p.decls
  with
  | Some name ->
      Alcotest.check span_t "T-PAR-62 State" (sp (3, 11) (3, 16)) name.span
  | None -> Alcotest.fail "T-PAR-62: sem inductive"

let replace_first ~sub ~by s =
  let n = String.length sub in
  let rec go i =
    if i + n > String.length s then Alcotest.failf "%S não está em %S" sub s
    else if String.sub s i n = sub then
      String.sub s 0 i ^ by ^ String.sub s (i + n) (String.length s - i - n)
    else go (i + 1)
  in
  go 0

let t_par_63 () =
  let lines =
    List.mapi
      (fun i l -> if i = 25 then replace_first ~sub:"0mutez" ~by:"5" l else l)
      (block 1)
  in
  let p = ok "T-PAR-63" (text lines) in
  let specs, _ = entry_named "withdraw" p in
  match (List.nth specs 3).cond.edesc with
  | Binop { right; _ } ->
      Alcotest.(check string) "T-PAR-63 literal" "5" (show right);
      Alcotest.check span_t "T-PAR-63 span" (sp (26, 26) (26, 27)) right.espan
  | _ -> Alcotest.fail "T-PAR-63: forma"

let t_par_75 () =
  let snippets =
    [
      "entry e() := { ops := [], storage := storage }";
      "def f(x : Nat) : Nat := f(x)";
      "def g(x : Nat) : Nat := let x := 1 in x";
      "def h() : Nat := List.length([])";
      "def k(a : Address) : Bool := a < a";
      "def n() : Timestamp := ctx.now";
      "entry e() := { ops := [], storage := storage, extra := 1 }";
      "entry e() ensures true := { ops := [], storage := storage }";
      "def o(l : List[Operation]) : Tez := Ops.total(l)";
      "structure Storage where pending : List[Operation] end";
      "inductive T where | A | Some end";
      "def m(x : Nat) : Bool := match x with | _ => true end";
      "def d() : Nat := 1 - 2";
      "def z() : Nat := 10 / 0";
    ]
  in
  Alcotest.(check int) "T-PAR-75 são 14" 14 (List.length snippets);
  List.iter
    (fun t ->
      ignore
        (ok ("T-PAR-75 " ^ t)
           ("contract C\nstructure Storage where\n  x : Nat\nend\n" ^ t
          ^ "\nentry main() := { ops := [], storage := storage }\n")))
    snippets;
  let guard = "  requires ctx.sender == storage.owner" in
  let vault = block 1 in
  Alcotest.(check bool) "T-PAR-75 a guarda existe" true (List.mem guard vault);
  ignore
    (ok "T-PAR-75 sem a guarda"
       (text (List.filter (fun l -> l <> guard) vault)))

(* C.7 Ponto de entrada de expressão *)

let scen = "s.scenario"

let parse_slice src =
  let o = Lexer.tokenize ~file:scen src in
  let toks = List.filter (fun l -> l.Lexer.tok <> Tokens.EOF) o.tokens in
  let after = (List.hd toks).Lexer.startp in
  Parse.parse_expr ~source:src ~after toks

let line5 s = "\n\n\n\n" ^ s

let t_par_80 () =
  match parse_slice (line5 "a + b") with
  | Ok e ->
      Alcotest.(check string) "T-PAR-80" "Add(a, b)" (show e);
      Alcotest.check span_t "T-PAR-80 span"
        (sp ~file:scen (5, 1) (5, 6))
        e.espan
  | Error ds -> Alcotest.failf "T-PAR-80: %s" (describe (one "T-PAR-80" ds))

let slice_err name src code span =
  match parse_slice src with
  | Error ds -> check_diag name (one name ds) code span
  | Ok _ -> Alcotest.failf "%s: esperava erro" name

let t_par_81 () =
  slice_err "T-PAR-81" (line5 "a b") E101 (sp ~file:scen (5, 3) (5, 4))

let t_par_82 () =
  match parse_slice (line5 "match x with | A => 1 end") with
  | Ok e ->
      Alcotest.(check string)
        "T-PAR-82" "Match(x, [PCtor(A, []) => 1])" (show e)
  | Error ds -> Alcotest.failf "T-PAR-82: %s" (describe (one "T-PAR-82" ds))

(* T-PAR-90 e 91 (DT-088) *)

let t_par_90 () =
  let d = err "T-PAR-90" (src_e "[()]") in
  check_diag "T-PAR-90" d E101 (sp (3, 3) (3, 4));
  Alcotest.(check int) "T-PAR-90 sem correção" 0 (List.length d.fixes)

let t_par_91 () =
  match parse_slice (line5 "a b") with
  | Error ds ->
      let shown = expected_of "T-PAR-91" (one "T-PAR-91" ds) in
      Alcotest.(check bool)
        "T-PAR-91 end of expression" true
        (List.mem "end of expression" shown);
      Alcotest.(check bool)
        "T-PAR-91 sem end of file" false
        (List.mem "end of file" shown)
  | Ok _ -> Alcotest.fail "T-PAR-91: esperava erro"

let t_par_83 () =
  slice_err "T-PAR-83" (line5 "  a +") E101 (sp ~file:scen (5, 6) (5, 6))

(* C.8 Spans dos nós *)

let t_par_85 () =
  let e = expr "T-PAR-85" "let x := 1 in x + 1" in
  Alcotest.check span_t "T-PAR-85 Let" (sp (3, 1) (3, 20)) e.espan;
  match e.edesc with
  | Let { body; _ } ->
      Alcotest.check span_t "T-PAR-85 corpo" (sp (3, 15) (3, 20)) body.espan
  | _ -> Alcotest.fail "T-PAR-85: forma"

let t_par_86 () =
  Alcotest.check span_t "T-PAR-86"
    (sp (3, 1) (3, 19))
    (expr "T-PAR-86" "if c then a else b").espan

let t_par_87 () =
  let e = expr "T-PAR-87" "match s with | A => 1 end" in
  Alcotest.check span_t "T-PAR-87 Match" (sp (3, 1) (3, 26)) e.espan;
  match e.edesc with
  | Match { header; arms = [ a ]; _ } ->
      Alcotest.check span_t "T-PAR-87 cabeçalho" (sp (3, 1) (3, 13)) header;
      Alcotest.check span_t "T-PAR-87 braço" (sp (3, 14) (3, 22)) a.aspan
  | _ -> Alcotest.fail "T-PAR-87: forma"

let t_par_88 () =
  List.iter
    (fun (e, stop) ->
      Alcotest.check span_t ("T-PAR-88 " ^ e)
        (sp (3, 1) (3, stop))
        (expr "T-PAR-88" e).espan)
    [ ("f(a, b)", 8); ("List.length(xs)", 16); ("a.b", 4) ]

let t_par_89 () =
  let e = expr "T-PAR-89" "a /- x -/ + b" in
  Alcotest.check span_t "T-PAR-89 Binop" (sp (3, 1) (3, 14)) e.espan;
  match e.edesc with
  | Binop { right; _ } ->
      Alcotest.check span_t "T-PAR-89 b" (sp (3, 13) (3, 14)) right.espan
  | _ -> Alcotest.fail "T-PAR-89: forma"

(* C.4 E102, E103 e fim do arquivo (006b) *)

let not_closed kw = "'" ^ kw ^ "' starting here is not closed with 'end'"

let t_par_56 () =
  check_err ~message:(not_closed "structure") "T-PAR-56"
    "contract C\nstructure S where\n  a : Nat\nentry e() := 1\n" E102
    (sp (2, 1) (2, 10))

let t_par_57 () =
  check_err "T-PAR-57"
    "contract C\ninductive T where\n  | A\ndef f() : Nat := 1\n" E102
    (sp (2, 1) (2, 10))

let t_par_58 () =
  check_err ~message:(not_closed "match") "T-PAR-58 (a)"
    "contract C\ndef f(x : T) : Nat :=\n  match x with\n  | A => 1\n" E102
    (sp (3, 3) (3, 8));
  check_err "T-PAR-58 (b)"
    "contract C\ndef f(x : T) : Nat :=\n  (match x with | A => 1)\n" E102
    (sp (3, 4) (3, 9))

let t_par_59 () =
  check_err "T-PAR-59 (a) dois abertos"
    "contract C\n\
     def f(x : T) : Nat :=\n\
    \  match x with\n\
    \  | A => match x with\n\
    \         | B => 1\n"
    E102
    (sp (4, 10) (4, 15));
  check_err "T-PAR-59 (b) só o interno fechado"
    "contract C\n\
     def f(x : T) : Nat :=\n\
    \  match x with\n\
    \  | A => match x with | B => 1 end\n"
    E102
    (sp (3, 3) (3, 8));
  check_err "T-PAR-59 (c) controle"
    "contract C\ndef f(x : T) : Nat :=\n  match x with | A => 1 2\n" E101
    (sp (3, 25) (3, 26))

let header_msg = "a file must start with exactly one 'contract' header"

let t_par_64 () =
  check_err "T-PAR-64 vazio" "" E103 (sp (1, 1) (1, 1));
  check_err "T-PAR-64 comentário" "-- x\n" E103 (sp (2, 1) (2, 1))

let t_par_65 () =
  check_err "T-PAR-65 structure" "structure S where end\n" E103
    (sp (1, 1) (1, 10));
  check_err "T-PAR-65 +" "+\n" E103 (sp (1, 1) (1, 2))

let t_par_66 () =
  check_err "T-PAR-66 seguido" "contract C\ncontract D\n" E103
    (sp (2, 1) (2, 9));
  check_err "T-PAR-66 depois de def"
    "contract C\ndef f() : Nat := 1\ncontract D\n" E103
    (sp (3, 1) (3, 9))

let t_par_67 () =
  check_err "T-PAR-67 expressão" "contract C\ndef f() : Nat := contract\n" E101
    (sp (2, 18) (2, 26));
  check_err "T-PAR-67 structure" "contract C\nstructure S where\n  contract\n"
    E101
    (sp (3, 3) (3, 11))

let t_par_69 () =
  check_err ~message:header_msg "T-PAR-69" "" E103 (sp (1, 1) (1, 1))

(* C.6 Robustez por prefixos (T-PAR-84) *)

let final_pos s =
  String.fold_left
    (fun (l, c) ch -> if ch = '\n' then (l + 1, 1) else (l, c + 1))
    (1, 1) s

let pos_le (a : Loc.pos) (l, c) = a.line < l || (a.line = l && a.col <= c)
let allowed = Code.[ E001; E002; E003; E004; E005; E101; E102; E103 ]

let t_par_84 () =
  let n = ref 0 in
  List.iteri
    (fun i b ->
      let s = text b in
      for k = 0 to String.length s do
        incr n;
        let p = String.sub s 0 k in
        let name = Printf.sprintf "T-PAR-84 bloco %d, prefixo %d" i k in
        match Parse.parse_program ~file p with
        | Ok _ -> ()
        | Error [ d ] ->
            if not (List.mem d.code allowed) then
              Alcotest.failf "%s: código %s" name (Code.to_string d.code);
            let fl, fc = final_pos p in
            if
              not
                (pos_le d.span.start (d.span.stop.line, d.span.stop.col)
                && pos_le d.span.stop (fl, fc))
            then Alcotest.failf "%s: span %s fora do prefixo" name (describe d)
        | Error ds -> Alcotest.failf "%s: %d diagnósticos" name (List.length ds)
        | exception e ->
            Alcotest.failf "%s: exceção %s" name (Printexc.to_string e)
      done;
      ignore (ok (Printf.sprintf "T-PAR-84 bloco %d inteiro" i) s))
    (Lazy.force blocks);
  Alcotest.(check int) "T-PAR-84 prefixos" 4138 !n;
  check_err "T-PAR-84 prefixo vazio" "" E103 (sp (1, 1) (1, 1))

let () =
  let tc name f = Alcotest.test_case name `Quick f in
  Alcotest.run "Parse"
    [
      ( "programa e declarações",
        [
          tc "T-PAR-01" t_par_01;
          tc "T-PAR-02" t_par_02;
          tc "T-PAR-03" t_par_03;
          tc "T-PAR-04" t_par_04;
          tc "T-PAR-05" t_par_05;
          tc "T-PAR-06 ordem das cláusulas" t_par_06;
          tc "T-PAR-07" t_par_07;
          tc "T-PAR-08" t_par_08;
          tc "T-PAR-09" t_par_09;
          tc "T-PAR-10" t_par_10;
          tc "T-PAR-11" t_par_11;
          tc "T-PAR-12" t_par_12;
          tc "T-PAR-13" t_par_13;
          tc "T-PAR-14" t_par_14;
        ] );
      ( "expressões",
        [
          tc "T-PAR-20" t_par_20;
          tc "T-PAR-21" t_par_21;
          tc "T-PAR-22" t_par_22;
          tc "T-PAR-23" t_par_23;
          tc "T-PAR-24" t_par_24;
          tc "T-PAR-25" t_par_25;
          tc "T-PAR-26" t_par_26;
          tc "T-PAR-27" t_par_27;
          tc "T-PAR-28" t_par_28;
          tc "T-PAR-29" t_par_29;
          tc "T-PAR-30" t_par_30;
          tc "T-PAR-31" t_par_31;
          tc "T-PAR-32" t_par_32;
          tc "T-PAR-33" t_par_33;
          tc "T-PAR-34" t_par_34;
          tc "T-PAR-35" t_par_35;
          tc "T-PAR-36" t_par_36;
          tc "T-PAR-37" t_par_37;
          tc "T-PAR-38" t_par_38;
          tc "T-PAR-39" t_par_39;
          tc "T-PAR-40 parênteses vazios" t_par_40;
          tc "T-PAR-41 ponto depois de construtor" t_par_41;
          tc "T-PAR-42" t_par_42;
          tc "T-PAR-43 registro vazio" t_par_43;
          tc "T-PAR-44" t_par_44;
          tc "T-PAR-45" t_par_45;
          tc "T-PAR-46" t_par_46;
          tc "T-PAR-47" t_par_47;
          tc "T-PAR-48" t_par_48;
          tc "T-PAR-49" t_par_49;
          tc "T-PAR-50 _ como nome" t_par_50;
          tc "T-PAR-90 sem correção fora de UIDENT ( )" t_par_90;
        ] );
      ( "mensagens do E101",
        [
          tc "T-PAR-51" t_par_51;
          tc "T-PAR-52" t_par_52;
          tc "T-PAR-53 esperados" t_par_53;
          tc "T-PAR-54" t_par_54;
          tc "T-PAR-55 categorias" t_par_55;
          tc "T-PAR-76 sem categoria type" t_par_76;
          tc "T-PAR-68" t_par_68;
        ] );
      ( "primeiro erro e parada",
        [
          tc "T-PAR-70" t_par_70;
          tc "T-PAR-71" t_par_71;
          tc "T-PAR-72" t_par_72;
          tc "T-PAR-73" t_par_73;
          tc "T-PAR-74" t_par_74;
        ] );
      ( "definição como oráculo",
        [
          tc "T-PAR-60 extrator" t_par_60;
          tc "T-PAR-61 blocos" t_par_61;
          tc "T-PAR-62 Escrow" t_par_62;
          tc "T-PAR-63 TimeLockVault com 5" t_par_63;
          tc "T-PAR-75 trechos da §11.5" t_par_75;
        ] );
      ( "ponto de entrada de expressão",
        [
          tc "T-PAR-80" t_par_80;
          tc "T-PAR-81" t_par_81;
          tc "T-PAR-82" t_par_82;
          tc "T-PAR-83" t_par_83;
          tc "T-PAR-91 fim de expressão nos esperados" t_par_91;
        ] );
      ( "spans dos nós",
        [
          tc "T-PAR-85" t_par_85;
          tc "T-PAR-86" t_par_86;
          tc "T-PAR-87" t_par_87;
          tc "T-PAR-88" t_par_88;
          tc "T-PAR-89" t_par_89;
        ] );
      ( "E102, E103 e fim do arquivo",
        [
          tc "T-PAR-56 E102 structure" t_par_56;
          tc "T-PAR-57 E102 inductive" t_par_57;
          tc "T-PAR-58 E102 match" t_par_58;
          tc "T-PAR-59 blocos aninhados" t_par_59;
          tc "T-PAR-64 E103 sem cabeçalho" t_par_64;
          tc "T-PAR-65 E103 sem cabeçalho" t_par_65;
          tc "T-PAR-66 E103 repetido" t_par_66;
          tc "T-PAR-67 contract onde só cabe outra coisa" t_par_67;
          tc "T-PAR-69 mensagem do E103" t_par_69;
        ] );
      ("robustez", [ tc "T-PAR-84 prefixos" t_par_84 ]);
    ]
