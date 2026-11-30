(* Casos T-HUM-01 a T-HUM-06 de specs/M0-testes.md, versão 4.3 (JC-M0-009b).
   Versão mínima do human (DT-016; DOI-13). Não é tratamento experimental: a
   D1 terá renderizador próprio no M5 (DT-029, EXP-09). As saídas exatas de
   T-HUM-02 e T-HUM-05 são congeladas (protocolo local 0.6, §6). *)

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

(* Fixture d1005 da seção E da especificação. *)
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

let render ?(sources = fun _ -> None) l = Render_human.render ~sources l
let t_hum_01 () = Alcotest.(check string) "T-HUM-01" "" (render [])

let t_hum_02 () =
  Alcotest.(check string)
    "T-HUM-02"
    "error[E301]: type mismatch: expected 'Tez', found 'Nat'\n\
    \  --> vault.jus:26:26\n"
    (render [ d1005 ])

let t_hum_03 () =
  let l = [ d1005; d W602 (s "a.jus" (1, 9) (1, 13)) ] in
  Alcotest.(check string) "T-HUM-03" (render l) (render l)

let t_hum_04 () =
  let out = render [ d W602 (s "a.jus" (1, 9) (1, 13)) ] in
  Alcotest.(check bool)
    "T-HUM-04 primeira linha começa com warning[W602]: " true
    (String.starts_with ~prefix:"warning[W602]: " out)

let t_hum_05 () =
  Alcotest.(check string)
    "T-HUM-05"
    "warning[W602]: m\n  --> a.jus:1:9\nerror[E201]: m\n  --> b.jus:1:1\n"
    (render
       [ d W602 (s "a.jus" (1, 9) (1, 13)); d E201 (s "b.jus" (1, 1) (1, 2)) ])

let t_hum_06 () =
  let l = [ d1005; d W602 (s "a.jus" (1, 9) (1, 13)) ] in
  Alcotest.(check string)
    "T-HUM-06"
    (render ~sources:(fun _ -> None) l)
    (render ~sources:(fun _ -> Some "contract C") l)

let () =
  let case id name f = Alcotest.test_case (id ^ " " ^ name) `Quick f in
  Alcotest.run "Render_human"
    [
      ( "human",
        [
          case "T-HUM-01" "lista vazia" t_hum_01;
          case "T-HUM-02" "duas linhas de d1005" t_hum_02;
          case "T-HUM-03" "determinismo" t_hum_03;
          case "T-HUM-04" "severidade dos W" t_hum_04;
          case "T-HUM-05" "blocos em ordem, sem linha em branco" t_hum_05;
          case "T-HUM-06" "independência de sources" t_hum_06;
        ] );
    ]
