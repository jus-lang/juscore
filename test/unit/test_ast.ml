(* Casos T-AST-01 a T-AST-04 de specs/M1-testes.md, versão 1.3 (JC-M1-004). *)

open Ast

let sp (l1, c1) (l2, c2) =
  {
    Loc.file = "t.jus";
    start = { Loc.line = l1; col = c1 };
    stop = { Loc.line = l2; col = c2 };
  }

let pp_span fmt (x : Loc.span) =
  Format.fprintf fmt "s(%s,%d:%d,%d:%d)" x.file x.start.line x.start.col
    x.stop.line x.stop.col

let span = Alcotest.testable pp_span ( = )
let id name (l, c) = { name; span = sp (l, c) (l, c + String.length name) }
let e d = { edesc = d; espan = sp (1, 1) (1, 2) }
let x = e (Var (id "x" (1, 1)))

let nat =
  {
    tdesc = TName { name = id "Nat" (1, 1); args = [] };
    tspan = sp (1, 1) (1, 4);
  }

(* T-AST-01: um rótulo por construtor. Os [function] abaixo são exaustivos: um
   construtor a mais na [Ast] dispara o aviso 8, que é erro no perfil dev. *)

let literal_tag = function
  | LBool _ -> "LBool"
  | LNat _ -> "LNat"
  | LTez _ -> "LTez"
  | LString _ -> "LString"
  | LAddress _ -> "LAddress"

let binop_tag = function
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

let expr_tag = function
  | Lit _ -> "Lit"
  | Var _ -> "Var"
  | Call _ -> "Call"
  | ModCall _ -> "ModCall"
  | Ctor _ -> "Ctor"
  | Field _ -> "Field"
  | RecordLit _ -> "RecordLit"
  | RecordUpdate _ -> "RecordUpdate"
  | ListLit _ -> "ListLit"
  | Annot _ -> "Annot"
  | Let _ -> "Let"
  | If _ -> "If"
  | Match _ -> "Match"
  | Binop _ -> "Binop"
  | Not _ -> "Not"

let pattern_tag = function PWild _ -> "PWild" | PCtor _ -> "PCtor"
let subpat_tag = function SWild _ -> "SWild" | SVar _ -> "SVar"

let decl_tag = function
  | Struct _ -> "Struct"
  | Inductive _ -> "Inductive"
  | Def _ -> "Def"
  | Entry _ -> "Entry"

(* As duas formas de argumentos de [Ctor] e [PCtor] (DT-079). *)
let args_form = function [] -> "sem parênteses" | _ :: _ -> "com argumentos"
let strings = Alcotest.(list string)

let t_ast_01_literal () =
  Alcotest.check strings "T-AST-01 literal"
    [ "LBool"; "LNat"; "LTez"; "LString"; "LAddress" ]
    (List.map literal_tag
       [ LBool true; LNat Z.one; LTez Z.zero; LString "s"; LAddress "tz1" ])

let t_ast_01_binop () =
  Alcotest.check strings "T-AST-01 binop"
    [
      "Add";
      "Sub";
      "Mul";
      "Div";
      "Mod";
      "Eq";
      "Neq";
      "Lt";
      "Le";
      "Gt";
      "Ge";
      "And";
      "Or";
    ]
    (List.map binop_tag
       [ Add; Sub; Mul; Div; Mod; Eq; Neq; Lt; Le; Gt; Ge; And; Or ])

let t_ast_01_expr () =
  let init = { field = id "a" (1, 1); value = x } in
  let arm =
    { pat = PWild (sp (1, 1) (1, 2)); body = x; aspan = sp (1, 1) (1, 2) }
  in
  Alcotest.check strings "T-AST-01 expr_desc"
    [
      "Lit";
      "Var";
      "Call";
      "ModCall";
      "Ctor";
      "Field";
      "RecordLit";
      "RecordUpdate";
      "ListLit";
      "Annot";
      "Let";
      "If";
      "Match";
      "Binop";
      "Not";
    ]
    (List.map expr_tag
       [
         Lit (LNat Z.one);
         Var (id "x" (1, 1));
         Call { name = id "f" (1, 1); args = [ x ] };
         ModCall
           {
             modname = id "List" (1, 1);
             name = id "length" (1, 6);
             args = [ x ];
           };
         Ctor { name = id "Some" (1, 1); args = [ x ] };
         Field { record = x; name = id "a" (1, 3) };
         RecordLit [ init ];
         RecordUpdate { record = x; fields = [ init ] };
         ListLit [ x ];
         Annot { value = x; ty = nat };
         Let { name = id "y" (1, 5); ty = None; bound = x; body = x };
         If { cond = x; then_branch = x; else_branch = x };
         Match { scrutinee = x; arms = [ arm ]; header = sp (1, 1) (1, 13) };
         Binop { op = Add; left = x; right = x };
         Not x;
       ])

let t_ast_01_pattern () =
  Alcotest.check strings "T-AST-01 pattern" [ "PWild"; "PCtor" ]
    (List.map pattern_tag
       [
         PWild (sp (1, 1) (1, 2)); PCtor { name = id "A" (1, 1); subpats = [] };
       ]);
  Alcotest.check strings "T-AST-01 subpat" [ "SWild"; "SVar" ]
    (List.map subpat_tag [ SWild (sp (1, 1) (1, 2)); SVar (id "x" (1, 1)) ])

let t_ast_01_decl () =
  let fld = { fname = id "a" (1, 1); fty = nat } in
  Alcotest.check strings "T-AST-01 decl"
    [ "Struct"; "Inductive"; "Def"; "Entry" ]
    (List.map decl_tag
       [
         Struct
           { name = id "S" (1, 1); fields = [ fld ]; span = sp (1, 1) (1, 2) };
         Inductive
           {
             name = id "T" (1, 1);
             ctors = [ { cname = id "A" (1, 1); cfields = [ fld ] } ];
             span = sp (1, 1) (1, 2);
           };
         Def
           {
             name = id "f" (1, 1);
             params = [ { pname = id "a" (1, 1); pty = nat } ];
             ret = nat;
             specs = [];
             body = x;
             span = sp (1, 1) (1, 2);
           };
         Entry
           {
             name = id "e" (1, 1);
             params = [];
             specs = [];
             body = x;
             span = sp (1, 1) (1, 2);
           };
       ])

(* [Ctor] e [PCtor] nas duas formas de argumentos (DT-079). *)
let t_ast_01_args () =
  let forms = [ "sem parênteses"; "com argumentos" ] in
  let ctor_args = function Ctor { args; _ } -> args | _ -> [] in
  let pctor_subpats = function
    | PCtor { subpats; _ } -> subpats
    | PWild _ -> []
  in
  Alcotest.check strings "T-AST-01 Ctor" forms
    (List.map
       (fun args -> args_form (ctor_args (Ctor { name = id "C" (1, 1); args })))
       [ []; [ x ] ]);
  Alcotest.check strings "T-AST-01 PCtor" forms
    (List.map
       (fun subpats ->
         args_form (pctor_subpats (PCtor { name = id "C" (1, 1); subpats })))
       [ []; [ SVar (id "y" (1, 3)); SWild (sp (1, 6) (1, 7)) ] ])

let spec kind = { kind; cond = x; sspan = sp (1, 1) (1, 2) }

let kind_name (s : spec) =
  match s.kind with `Requires -> "requires" | `Ensures -> "ensures"

let t_ast_02 () =
  let d =
    Def
      {
        name = id "f" (2, 5);
        params = [];
        ret = nat;
        specs = [ spec `Requires; spec `Ensures; spec `Requires ];
        body = x;
        span = sp (2, 1) (6, 9);
      }
  in
  let specs = match d with Def { specs; _ } -> specs | _ -> [] in
  Alcotest.check strings "T-AST-02"
    [ "requires"; "ensures"; "requires" ]
    (List.map kind_name specs)

let t_ast_03 () =
  let nat = "123456789012345678901234567890" in
  let tez = "9223372036854775807" in
  let value = function LNat z | LTez z -> Z.to_string z | _ -> "" in
  Alcotest.(check string) "T-AST-03 LNat" nat (value (LNat (Z.of_string nat)));
  Alcotest.(check string) "T-AST-03 LTez" tez (value (LTez (Z.of_string tez)))

let t_ast_04 () =
  let header = sp (43, 3) (43, 27) in
  let m =
    {
      edesc = Match { scrutinee = x; arms = []; header };
      espan = sp (43, 3) (53, 6);
    }
  in
  match m.edesc with
  | Match { header = h; _ } -> Alcotest.check span "T-AST-04" header h
  | _ -> Alcotest.fail "T-AST-04: não é Match"

let () =
  Alcotest.run "Ast"
    [
      ( "ast",
        [
          Alcotest.test_case "T-AST-01 literal" `Quick t_ast_01_literal;
          Alcotest.test_case "T-AST-01 binop" `Quick t_ast_01_binop;
          Alcotest.test_case "T-AST-01 expr_desc" `Quick t_ast_01_expr;
          Alcotest.test_case "T-AST-01 pattern e subpat" `Quick t_ast_01_pattern;
          Alcotest.test_case "T-AST-01 decl" `Quick t_ast_01_decl;
          Alcotest.test_case "T-AST-01 formas de argumentos" `Quick
            t_ast_01_args;
          Alcotest.test_case "T-AST-02 ordem das cláusulas" `Quick t_ast_02;
          Alcotest.test_case "T-AST-03 Z.t" `Quick t_ast_03;
          Alcotest.test_case "T-AST-04 cabeçalho do match" `Quick t_ast_04;
        ] );
    ]
