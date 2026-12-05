(* Casos T-AJS-01 a T-AJS-11 de specs/M1-testes.md, versão 1.7 (JC-M1-007).
   As árvores vêm do Parse; o JSON é inspecionado com Yojson.Safe.Util. As
   chaves de cada nó (D) são as do ast_json.mli (DT-092). *)

module U = Yojson.Safe.Util

let file = "t.jus"

let ok s =
  match Parse.parse_program ~file s with
  | Ok p -> p
  | Error _ -> Alcotest.failf "parse falhou: %S" s

let json s = Ast_json.program (ok s)

(* E(e): o corpo de [def f() : Nat :=], como na especificação. *)
let src_e e = "contract C\ndef f() : Nat :=\n" ^ e ^ "\n"
let body e = json (src_e e) |> U.member "decls" |> U.index 0 |> U.member "body"
let str = U.to_string
let strings = Alcotest.(list string)

(* Todos os objetos de um JSON, em profundidade. *)
let rec objects (j : Yojson.Safe.t) =
  match j with
  | `Assoc kvs -> j :: List.concat_map (fun (_, v) -> objects v) kvs
  | `List l -> List.concat_map objects l
  | _ -> []

let keys (j : Yojson.Safe.t) =
  match j with `Assoc kvs -> List.map fst kvs | _ -> []

(* Oráculo: os blocos jus da definição, como no T-PAR-60. *)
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
               if l = "```" then
                 scan
                   (String.concat "" (List.rev_map (fun l -> l ^ "\n") ls)
                   :: acc)
                   None rest
               else scan acc (Some (l :: ls)) rest)
     in
     scan [] None lines)

let escrow () = List.nth (Lazy.force blocks) 2

let t_ajs_01 () =
  Alcotest.(check string)
    "T-AJS-01"
    "{\"file\":\"t.jus\",\"contract\":{\"name\":\"C\",\"span\":{\"start\":{\"line\":1,\"col\":10},\"end\":{\"line\":1,\"col\":11}}},\"decls\":[]}\n"
    (Ast_json.to_string (ok "contract C"))

(* Um nó de cada [kind]. *)
let every_kind =
  "contract C\n\
   structure S where\n\
  \  a : Nat\n\
   end\n\
   inductive T where\n\
  \  | A\n\
  \  | B(x : Nat, y : Nat)\n\
   end\n\
   def f(p : Nat) : Nat\n\
  \  requires p > 0\n\
   := p\n\
   entry e(t : T) :=\n\
  \  let r := { a := 1 } in\n\
  \  let u := { r with a := 2 } in\n\
  \  if !true then (u.a : Nat) + List.length([B(1, 2)]) + f(1)\n\
  \  else match t with | B(_, v) => v | _ => 0 end\n"

(* As chaves de cada [kind] (D, ast_json.mli). Os [kind] que aparecem em mais
   de um contexto têm mais de uma forma. *)
let expected_keys =
  [
    ("lit", [ [ "kind"; "value"; "span" ] ]);
    ("var", [ [ "kind"; "name"; "span" ]; [ "kind"; "name" ] ]);
    ("call", [ [ "kind"; "name"; "args"; "span" ] ]);
    ("modcall", [ [ "kind"; "module"; "name"; "args"; "span" ] ]);
    ("ctor", [ [ "kind"; "name"; "args"; "span" ]; [ "kind"; "name"; "args" ] ]);
    ("field", [ [ "kind"; "record"; "name"; "span" ] ]);
    ("record", [ [ "kind"; "fields"; "span" ] ]);
    ("update", [ [ "kind"; "record"; "fields"; "span" ] ]);
    ("list", [ [ "kind"; "elements"; "span" ] ]);
    ("annot", [ [ "kind"; "value"; "ty"; "span" ] ]);
    ("let", [ [ "kind"; "name"; "ty"; "bound"; "body"; "span" ] ]);
    ("if", [ [ "kind"; "cond"; "then"; "else"; "span" ] ]);
    ("match", [ [ "kind"; "scrutinee"; "arms"; "header"; "span" ] ]);
    ("binop", [ [ "kind"; "op"; "left"; "right"; "span" ] ]);
    ("not", [ [ "kind"; "operand"; "span" ] ]);
    ("wild", [ [ "kind"; "span" ] ]);
    ("structure", [ [ "kind"; "name"; "fields"; "span" ] ]);
    ("inductive", [ [ "kind"; "name"; "ctors"; "span" ] ]);
    ("def", [ [ "kind"; "name"; "params"; "ret"; "specs"; "body"; "span" ] ]);
    ("entry", [ [ "kind"; "name"; "params"; "specs"; "body"; "span" ] ]);
    ("requires", [ [ "kind"; "cond"; "span" ] ]);
    ("ensures", [ [ "kind"; "cond"; "span" ] ]);
    ("bool", [ [ "kind"; "value" ] ]);
    ("nat", [ [ "kind"; "value" ] ]);
    ("tez", [ [ "kind"; "value" ] ]);
    ("string", [ [ "kind"; "value" ] ]);
    ("address", [ [ "kind"; "value" ] ]);
  ]

let t_ajs_02 () =
  let objs = objects (json every_kind) in
  let with_kind =
    List.filter_map
      (fun o ->
        match U.member "kind" o with `String k -> Some (k, o) | _ -> None)
      objs
  in
  (* A regra: [kind] primeiro, [span] por último. *)
  List.iter
    (fun (k, o) ->
      let ks = keys o in
      Alcotest.(check string)
        ("T-AJS-02 kind primeiro em " ^ k)
        "kind" (List.hd ks);
      if List.mem "span" ks then
        Alcotest.(check string)
          ("T-AJS-02 span por último em " ^ k)
          "span"
          (List.nth ks (List.length ks - 1)))
    with_kind;
  (* Um nó de cada kind da especificação. *)
  let seen = List.sort_uniq compare (List.map fst with_kind) in
  List.iter
    (fun k ->
      Alcotest.(check bool) ("T-AJS-02 presente: " ^ k) true (List.mem k seen))
    [
      "lit";
      "var";
      "call";
      "modcall";
      "ctor";
      "field";
      "record";
      "update";
      "list";
      "annot";
      "let";
      "if";
      "match";
      "binop";
      "not";
      "wild";
      "structure";
      "inductive";
      "def";
      "entry";
    ];
  (* As chaves de cada kind (D). *)
  List.iter
    (fun (k, o) ->
      match List.assoc_opt k expected_keys with
      | Some forms ->
          if not (List.mem (keys o) forms) then
            Alcotest.failf "T-AJS-02 chaves de %s: %s" k
              (String.concat ", " (keys o))
      | None -> Alcotest.failf "T-AJS-02 kind inesperado: %s" k)
    with_kind

let t_ajs_03 () =
  let b = body "a + b == c" in
  Alcotest.(check string) "T-AJS-03 de fora" "==" (str (U.member "op" b));
  Alcotest.(check string)
    "T-AJS-03 de dentro" "+"
    (str (U.member "op" (U.member "left" b)))

let t_ajs_04 () =
  let lit e = U.member "value" (body e) in
  let nat = "123456789012345678901234567890" in
  Alcotest.(check string) "T-AJS-04 nat" nat (str (U.member "value" (lit nat)));
  let t = lit "9223372036854775807mutez" in
  Alcotest.(check string) "T-AJS-04 tez kind" "tez" (str (U.member "kind" t));
  Alcotest.(check string)
    "T-AJS-04 tez" "9223372036854775807"
    (str (U.member "value" t))

let t_ajs_05 () =
  Alcotest.(check bool)
    "T-AJS-05 sem tipo" true
    (U.member "ty" (body "let x := 1 in x") = `Null);
  Alcotest.(check string)
    "T-AJS-05 com tipo" "Nat"
    (body "let x : Nat := 1 in x"
    |> U.member "ty" |> U.member "name" |> U.member "name" |> str)

let t_ajs_06 () =
  let d =
    json "contract C\ndef f() : Nat := g()\n" |> U.member "decls" |> U.index 0
  in
  let empty k j =
    Alcotest.(check bool) ("T-AJS-06 " ^ k) true (U.member k j = `List [])
  in
  empty "params" d;
  empty "specs" d;
  empty "args" (U.member "body" d)

let t_ajs_07 () =
  let s = Ast_json.to_string (ok (src_e "\"é\\n\"")) in
  let sub = "\"value\":\"é\\n\"" in
  let n = String.length sub in
  let rec has i =
    i + n <= String.length s && (String.sub s i n = sub || has (i + 1))
  in
  Alcotest.(check bool) "T-AJS-07 é como está e \\n do JSON" true (has 0)

let t_ajs_08 () =
  let s =
    "contract C\n\
     def f(a : Nat, b : Nat) : Nat\n\
    \  requires a > 0\n\
    \  ensures result >= a\n\
    \  requires b > 0\n\
     := a + b\n"
  in
  Alcotest.check strings "T-AJS-08"
    [ "requires"; "ensures"; "requires" ]
    (json s |> U.member "decls" |> U.index 0 |> U.member "specs" |> U.to_list
    |> List.map (fun c -> str (U.member "kind" c)))

let t_ajs_09 () =
  let p = ok (escrow ()) in
  Alcotest.(check string)
    "T-AJS-09" (Ast_json.to_string p) (Ast_json.to_string p)

let t_ajs_10 () =
  let all = objects (json (escrow ())) |> List.concat_map keys in
  Alcotest.(check bool) "T-AJS-10 sem a chave type" false (List.mem "type" all)

let t_ajs_11 () =
  let args e = U.member "args" (body e) |> U.to_list |> List.length in
  Alcotest.(check int) "T-AJS-11 Locked" 0 (args "Locked");
  Alcotest.(check int) "T-AJS-11 Some(x)" 1 (args "Some(x)")

let () =
  let tc name f = Alcotest.test_case name `Quick f in
  Alcotest.run "Ast_json"
    [
      ( "ast_json",
        [
          tc "T-AJS-01 texto exato" t_ajs_01;
          tc "T-AJS-02 um nó de cada kind" t_ajs_02;
          tc "T-AJS-03 op" t_ajs_03;
          tc "T-AJS-04 inteiros como strings" t_ajs_04;
          tc "T-AJS-05 ty" t_ajs_05;
          tc "T-AJS-06 listas vazias" t_ajs_06;
          tc "T-AJS-07 UTF-8" t_ajs_07;
          tc "T-AJS-08 ordem das cláusulas" t_ajs_08;
          tc "T-AJS-09 determinismo" t_ajs_09;
          tc "T-AJS-10 sem type" t_ajs_10;
          tc "T-AJS-11 args do ctor" t_ajs_11;
        ] );
    ]
