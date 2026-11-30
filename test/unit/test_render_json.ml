(* Casos T-JSON-01 a T-JSON-20 de specs/M0-testes.md, versão 4.3 (JC-M0-009a).
   O renderizador json básico não é a D3j (DT-011), mas é a sua base (DT-029,
   EXP-04): a saída exata do T-JSON-17 é estímulo experimental. *)

let s file (l1, c1) (l2, c2) =
  {
    Loc.file;
    start = { Loc.line = l1; col = c1 };
    stop = { Loc.line = l2; col = c2 };
  }

let d ?(message = "m") code span : Diagnostic.t =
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

let vault = s "vault.jus" (26, 26) (26, 27)

let d1005 : Diagnostic.t =
  {
    code = E301;
    message = "type mismatch: expected 'Tez', found 'Nat'";
    span = vault;
    expected = Some "Tez";
    found = Some "Nat";
    notes = [ "the left operand 'ctx.amount' has type 'Tez'" ];
    related = [];
    fixes =
      [
        {
          description = "write the amount in mutez";
          edits = [ ({ span = vault; text = "5mutez" } : Diagnostic.edit) ];
        };
        {
          description = "write the amount in tez";
          edits = [ ({ span = vault; text = "5tz" } : Diagnostic.edit) ];
        };
      ];
  }

let dfull : Diagnostic.t =
  {
    code = E401;
    message = "match is not exhaustive: missing 'Cancelled'";
    span = s "escrow.jus" (43, 3) (43, 27);
    expected = Some "A";
    found = Some "B";
    notes = [ "n" ];
    related =
      [
        {
          rspan = s "escrow.jus" (3, 11) (3, 16);
          rmessage = "'State' declared here";
        };
      ];
    fixes =
      [
        {
          description = "add an arm";
          edits =
            [
              ({
                 span = s "escrow.jus" (43, 27) (43, 27);
                 text = "| Cancelled => ...";
               }
                : Diagnostic.edit);
            ];
        };
      ];
  }

let render ?(sources = fun _ -> None) l = Render_json.render ~sources l
let parse l = Yojson.Safe.from_string (render l)

(* Normalização da ordem das chaves, para a comparação estrutural. *)
let rec normalize (j : Yojson.Safe.t) : Yojson.Safe.t =
  match j with
  | `Assoc kv ->
      `Assoc
        (List.sort
           (fun (a, _) (b, _) -> String.compare a b)
           (List.map (fun (k, v) -> (k, normalize v)) kv))
  | `List l -> `List (List.map normalize l)
  | other -> other

let json =
  Alcotest.testable
    (fun fmt j -> Format.pp_print_string fmt (Yojson.Safe.to_string j))
    (fun a b -> normalize a = normalize b)

let strings = Alcotest.(list string)

let objects l =
  match parse l with `List os -> os | _ -> Alcotest.fail "não é uma lista"

let only l =
  match objects l with [ o ] -> o | _ -> Alcotest.fail "esperado um objeto"

let keys = function
  | `Assoc kv -> List.map fst kv
  | _ -> Alcotest.fail "não é objeto"

let member k = function
  | `Assoc kv -> ( match List.assoc_opt k kv with Some v -> v | None -> `Null)
  | _ -> Alcotest.fail "não é objeto"

let to_str = function `String x -> x | _ -> Alcotest.fail "não é string"
let to_list = function `List x -> x | _ -> Alcotest.fail "não é lista"

(* Objeto da definição §10.5, extraído da própria definição em tempo de teste
   (DT-042, K2): o primeiro bloco "```json" depois do título "### 10.5", até o
   fechamento "```". Se não houver bloco antes do próximo título, o resultado
   é vazio e o T-JSON-02 falha. A leitura é preguiçosa, como no oráculo de
   test_code.ml, para não derrubar os outros casos. *)
let definition = "../../docs/juscore-language-definition.md"

let def_10_5 =
  lazy
    (let lines =
       In_channel.with_open_text definition In_channel.input_all
       |> String.split_on_char '\n'
     in
     let rec after_heading = function
       | [] -> []
       | l :: rest ->
           if String.starts_with ~prefix:"### 10.5" l then rest
           else after_heading rest
     in
     let rec after_fence = function
       | [] -> []
       | l :: rest ->
           if String.starts_with ~prefix:"#" l then []
           else if String.starts_with ~prefix:"```json" l then rest
           else after_fence rest
     in
     let rec until_close acc = function
       | [] -> List.rev acc
       | l :: rest ->
           if String.starts_with ~prefix:"```" l then List.rev acc
           else until_close (l :: acc) rest
     in
     String.concat "\n" (until_close [] (after_fence (after_heading lines))))

(* Saída esperada de T-JSON-17, copiada do bloco da especificação. *)
let golden_17 =
  {|[{"code":"E301","severity":"error","message":"type mismatch: expected 'Tez', found 'Nat'","span":{"file":"vault.jus","start":{"line":26,"col":26},"end":{"line":26,"col":27}},"expected":"Tez","found":"Nat","notes":["the left operand 'ctx.amount' has type 'Tez'"],"fixes":[{"description":"write the amount in mutez","edits":[{"span":{"start":{"line":26,"col":26},"end":{"line":26,"col":27}},"text":"5mutez"}]},{"description":"write the amount in tez","edits":[{"span":{"start":{"line":26,"col":26},"end":{"line":26,"col":27}},"text":"5tz"}]}]}]|}

let sp = s "a.jus" (1, 1) (1, 2)
let t_json_01 () = Alcotest.check json "T-JSON-01" (`List []) (parse [])

let t_json_02 () =
  let block = Lazy.force def_10_5 in
  Alcotest.(check bool)
    "T-JSON-02 bloco JSON da §10.5 encontrado na definição" true
    (String.trim block <> "");
  Alcotest.check json "T-JSON-02"
    (`List [ Yojson.Safe.from_string block ])
    (parse [ d1005 ])

let t_json_03 () =
  Alcotest.check strings "T-JSON-03" [ "warning"; "error" ]
    (List.map
       (fun o -> to_str (member "severity" o))
       (objects [ d W602 sp; d E301 sp ]))

let t_json_04 () =
  let o = only [ d E301 sp ] in
  Alcotest.(check bool)
    "T-JSON-04 sem expected" false
    (List.mem "expected" (keys o));
  Alcotest.(check bool) "T-JSON-04 sem found" false (List.mem "found" (keys o))

let t_json_05 () =
  let o = only [ d E301 sp ] in
  Alcotest.(check bool) "T-JSON-05 sem notes" false (List.mem "notes" (keys o));
  Alcotest.(check bool) "T-JSON-05 sem fixes" false (List.mem "fixes" (keys o))

let t_json_06 () =
  let x =
    {
      (d E202 sp) with
      related =
        [
          {
            rspan = s "state.jus" (3, 11) (3, 16);
            rmessage = "'State' declared here";
          };
        ];
    }
  in
  Alcotest.check json "T-JSON-06"
    (Yojson.Safe.from_string
       {|[{"span": {"file": "state.jus", "start": {"line": 3, "col": 11}, "end": {"line": 3, "col": 16}}, "message": "'State' declared here"}]|})
    (member "related" (only [ x ]))

let t_json_07 () =
  Alcotest.check strings "T-JSON-07" [ "W602"; "E201" ]
    (List.map
       (fun o -> to_str (member "code" o))
       (objects [ d W602 sp; d E201 (s "a.jus" (1, 1) (1, 2)) ]))

let t_json_08 () =
  let o = only [ d1005 ] in
  Alcotest.check strings "T-JSON-08 objeto"
    [
      "code";
      "severity";
      "message";
      "span";
      "expected";
      "found";
      "notes";
      "fixes";
    ]
    (keys o);
  Alcotest.check strings "T-JSON-08 span" [ "file"; "start"; "end" ]
    (keys (member "span" o))

let t_json_09 () =
  Alcotest.(check string)
    "T-JSON-09"
    (render [ d1005; dfull ])
    (render [ d1005; dfull ])

let t_json_10 () =
  let msg = "a\"b\\c\nd\te\000f" in
  let out = render [ d ~message:msg E301 sp ] in
  let body = String.sub out 0 (String.length out - 1) in
  Alcotest.(check bool)
    "T-JSON-10 nenhum controle 0x00-0x1F sem escape" true
    (String.for_all (fun c -> Char.code c >= 0x20) body);
  Alcotest.(check string)
    "T-JSON-10 leitura devolve o original" msg
    (to_str (member "message" (only [ d ~message:msg E301 sp ])))

let t_json_11 () =
  let msg = "invalid character '§'" in
  Alcotest.(check string)
    "T-JSON-11" msg
    (to_str (member "message" (only [ d ~message:msg E001 sp ])))

let t_json_12 () =
  List.iter
    (fun o ->
      Alcotest.(check bool)
        "T-JSON-12 sem explanation" false
        (List.mem "explanation" (keys o)))
    (objects [ d1005; dfull; d W602 sp ])

let t_json_13 () =
  Alcotest.(check string)
    "T-JSON-13"
    (render ~sources:(fun _ -> None) [ d1005; dfull ])
    (render ~sources:(fun _ -> Some "contract C") [ d1005; dfull ])

let t_json_14 () =
  Alcotest.(check string)
    "T-JSON-14" "dir/vault.jus"
    (to_str
       (member "file"
          (member "span" (only [ d E301 (s "dir/vault.jus" (1, 1) (1, 2)) ]))))

let t_json_15 () =
  Alcotest.(check string)
    "T-JSON-15" "/abs/vault.jus"
    (to_str
       (member "file"
          (member "span" (only [ d E301 (s "/abs/vault.jus" (1, 1) (1, 2)) ]))))

let t_json_16 () =
  let o = only [ dfull ] in
  Alcotest.check strings "T-JSON-16 objeto"
    [
      "code";
      "severity";
      "message";
      "span";
      "expected";
      "found";
      "notes";
      "related";
      "fixes";
    ]
    (keys o);
  Alcotest.check strings "T-JSON-16 span" [ "file"; "start"; "end" ]
    (keys (member "span" o));
  Alcotest.check strings "T-JSON-16 posição" [ "line"; "col" ]
    (keys (member "start" (member "span" o)));
  let r = List.hd (to_list (member "related" o)) in
  Alcotest.check strings "T-JSON-16 related" [ "span"; "message" ] (keys r);
  Alcotest.check strings "T-JSON-16 span de related" [ "file"; "start"; "end" ]
    (keys (member "span" r));
  let f = List.hd (to_list (member "fixes" o)) in
  Alcotest.check strings "T-JSON-16 fix" [ "description"; "edits" ] (keys f);
  let e = List.hd (to_list (member "edits" f)) in
  Alcotest.check strings "T-JSON-16 edit" [ "span"; "text" ] (keys e);
  Alcotest.check strings "T-JSON-16 span de edição do mesmo arquivo"
    [ "start"; "end" ]
    (keys (member "span" e))

let t_json_17 () =
  Alcotest.(check string) "T-JSON-17" (golden_17 ^ "\n") (render [ d1005 ])

let t_json_18 () =
  let x =
    {
      (d E301 sp) with
      fixes =
        [
          {
            description = "f";
            edits =
              [
                ({ span = s "a.jus" (1, 1) (1, 2); text = "x" }
                  : Diagnostic.edit);
                ({ span = s "a.jus" (2, 1) (2, 2); text = "y" }
                  : Diagnostic.edit);
              ];
          };
        ];
    }
  in
  let f = List.hd (to_list (member "fixes" (only [ x ]))) in
  Alcotest.check strings "T-JSON-18" [ "x"; "y" ]
    (List.map (fun e -> to_str (member "text" e)) (to_list (member "edits" f)))

let t_json_19 () =
  let x =
    {
      (d E301 sp) with
      fixes =
        [
          {
            description = "f";
            edits =
              [
                ({ span = s "b.jus" (1, 1) (1, 2); text = "t" }
                  : Diagnostic.edit);
                ({ span = s "a.jus" (2, 1) (2, 2); text = "u" }
                  : Diagnostic.edit);
              ];
          };
        ];
    }
  in
  let edits =
    to_list (member "edits" (List.hd (to_list (member "fixes" (only [ x ])))))
  in
  let other = member "span" (List.nth edits 0)
  and same = member "span" (List.nth edits 1) in
  Alcotest.check strings "T-JSON-19 outro arquivo" [ "file"; "start"; "end" ]
    (keys other);
  Alcotest.(check string)
    "T-JSON-19 arquivo da edição" "b.jus"
    (to_str (member "file" other));
  Alcotest.check strings "T-JSON-19 mesmo arquivo" [ "start"; "end" ]
    (keys same)

(* T-JSON-20 (especificação 4.3, DT-042): o arquivo da edição tem o mesmo texto
   do arquivo do diagnóstico, mas é outro objeto; a comparação da DOI-15 tem de
   ser estrutural. *)
let t_json_20 () =
  let file = String.concat "" [ "a"; ".jus" ] in
  Alcotest.(check bool)
    "T-JSON-20 textos são objetos distintos" true (file != "a.jus");
  let x =
    {
      (d E301 (s "a.jus" (1, 1) (1, 2))) with
      fixes =
        [
          {
            description = "f";
            edits =
              [
                ({ span = s file (1, 1) (1, 2); text = "t" } : Diagnostic.edit);
              ];
          };
        ];
    }
  in
  let e =
    List.hd
      (to_list
         (member "edits" (List.hd (to_list (member "fixes" (only [ x ]))))))
  in
  Alcotest.check strings "T-JSON-20 span da edição sem file" [ "start"; "end" ]
    (keys (member "span" e))

let () =
  let case id name f = Alcotest.test_case (id ^ " " ^ name) `Quick f in
  Alcotest.run "Render_json"
    [
      ( "json",
        [
          case "T-JSON-01" "lista vazia" t_json_01;
          case "T-JSON-02" "objeto da §10.5" t_json_02;
          case "T-JSON-03" "severidade derivada" t_json_03;
          case "T-JSON-04" "expected/found ausentes" t_json_04;
          case "T-JSON-05" "notes/fixes vazios" t_json_05;
          case "T-JSON-06" "related" t_json_06;
          case "T-JSON-07" "ordem preservada" t_json_07;
          case "T-JSON-08" "ordem das chaves de d1005" t_json_08;
          case "T-JSON-09" "determinismo" t_json_09;
          case "T-JSON-10" "escapes" t_json_10;
          case "T-JSON-11" "texto não ASCII" t_json_11;
          case "T-JSON-12" "sem explanation" t_json_12;
          case "T-JSON-13" "independência de sources" t_json_13;
          case "T-JSON-14" "caminho relativo" t_json_14;
          case "T-JSON-15" "caminho absoluto" t_json_15;
          case "T-JSON-16" "ordem de todas as chaves" t_json_16;
          case "T-JSON-17" "bytes exatos" t_json_17;
          case "T-JSON-18" "ordem das edições" t_json_18;
          case "T-JSON-19" "edição em outro arquivo" t_json_19;
          case "T-JSON-20" "igualdade estrutural de arquivos" t_json_20;
        ] );
    ]
