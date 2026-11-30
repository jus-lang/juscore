(* Casos T-REN-01 a T-REN-08 de specs/M0-testes.md, versão 4.4 (JC-M0-009b).
   Render.all é uma lista imutável e Render.find compara nomes de forma exata
   (DT-016; DOI-01; DOI-16). Os registros contêm uma função: compará-los com
   (=) levanta Invalid_argument, por isso os casos comparam pelo campo name. *)

let names = List.map (fun (r : Render.renderer) -> r.name) Render.all
let strings = Alcotest.(list string)

let found name =
  Option.map (fun (r : Render.renderer) -> r.name) (Render.find name)

let name_opt = Alcotest.(option string)

let t_ren_01 () =
  Alcotest.check name_opt "T-REN-01" (Some "json") (found "json")

let t_ren_02 () = Alcotest.check name_opt "T-REN-02" None (found "inexistente")

let t_ren_03 () =
  Alcotest.(check int)
    "T-REN-03 nomes sem repetição" (List.length names)
    (List.length (List.sort_uniq String.compare names))

let t_ren_04 () =
  List.iter
    (fun n ->
      Alcotest.(check bool)
        ("T-REN-04 " ^ n ^ " em all")
        true (List.mem n names);
      Alcotest.check name_opt ("T-REN-04 find " ^ n) (Some n) (found n))
    [ "human"; "json" ]

let t_ren_05 () =
  List.iter
    (fun (r : Render.renderer) ->
      Alcotest.(check string)
        ("T-REN-05 " ^ r.name) r.name (Option.get (Render.find r.name)).name)
    Render.all

let t_ren_06 () = Alcotest.check strings "T-REN-06" [ "human"; "json" ] names

let t_ren_07 () =
  List.iter
    (fun n ->
      Alcotest.check name_opt
        ("T-REN-07 find " ^ String.escaped n)
        None (found n))
    [ "JSON"; ""; " json" ]

(* T-REN-08 (especificação 4.4, DT-044): ligação entre o nome e a função. A
   fixture d1005 é a da seção E da especificação. *)
let vault =
  {
    Loc.file = "vault.jus";
    start = { Loc.line = 26; col = 26 };
    stop = { Loc.line = 26; col = 27 };
  }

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

let t_ren_08 () =
  let sources _ = None in
  let via name = (Option.get (Render.find name)).render ~sources [ d1005 ] in
  Alcotest.(check string)
    "T-REN-08 json"
    (Render_json.render ~sources [ d1005 ])
    (via "json");
  Alcotest.(check string)
    "T-REN-08 human"
    (Render_human.render ~sources [ d1005 ])
    (via "human")

let () =
  let case id name f = Alcotest.test_case (id ^ " " ^ name) `Quick f in
  Alcotest.run "Render"
    [
      ( "lista",
        [
          case "T-REN-01" "find json" t_ren_01;
          case "T-REN-02" "find inexistente" t_ren_02;
          case "T-REN-03" "nomes únicos" t_ren_03;
          case "T-REN-04" "human e json presentes" t_ren_04;
          case "T-REN-05" "find devolve o próprio renderizador" t_ren_05;
          case "T-REN-06" "lista exata e ordem" t_ren_06;
          case "T-REN-07" "comparação exata" t_ren_07;
          case "T-REN-08" "ligação entre nome e função" t_ren_08;
        ] );
    ]
