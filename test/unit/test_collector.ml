(* Casos T-COL-01 a T-COL-11 de specs/M0-testes.md, versão 4.2 (JC-M0-008).
   Ordenação pela DOI-04 (DT-023): arquivo, linha inicial, coluna inicial e
   código; estável; sem deduplicação. *)

(* s(f, l1:c1, l2:c2) e d(code, span) da notação da especificação. *)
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

let pp_diag fmt (x : Diagnostic.t) =
  Format.fprintf fmt "%s@%s:%d:%d(%S)" (Code.to_string x.code) x.span.file
    x.span.start.line x.span.start.col x.message

let diag = Alcotest.testable pp_diag ( = )
let diags = Alcotest.list diag

let collect l =
  let c = Collector.create () in
  List.iter (Collector.report c) l;
  Collector.to_list c

let t_col_01 () =
  Alcotest.check diags "T-COL-01" [] (Collector.to_list (Collector.create ()))

let t_col_02 () =
  let e201 = d E201 (s "b.jus" (1, 1) (1, 2))
  and e301 = d E301 (s "a.jus" (3, 5) (3, 6))
  and e302 = d E302 (s "a.jus" (3, 2) (3, 3))
  and w602 = d W602 (s "a.jus" (1, 9) (1, 13)) in
  Alcotest.check diags "T-COL-02" [ w602; e302; e301; e201 ]
    (collect [ e201; e301; e302; w602 ])

let t_col_03 () =
  let w402 = d W402 (s "a.jus" (5, 3) (5, 4))
  and e401 = d E401 (s "a.jus" (5, 3) (5, 4)) in
  Alcotest.check diags "T-COL-03" [ e401; w402 ] (collect [ w402; e401 ])

let t_col_04 () =
  let x = d ~message:"x" E301 (s "a.jus" (2, 2) (2, 3))
  and y = d ~message:"y" E301 (s "a.jus" (2, 2) (2, 3)) in
  Alcotest.check diags "T-COL-04" [ x; y ] (collect [ x; y ])

let t_col_05 () =
  let x = d E301 (s "a.jus" (2, 2) (2, 3)) in
  Alcotest.check diags "T-COL-05" [ x; x ] (collect [ x; x ])

let t_col_06 () =
  let c1 = Collector.create () and c2 = Collector.create () in
  Collector.report c1 (d E301 (s "a.jus" (1, 1) (1, 2)));
  Alcotest.check diags "T-COL-06" [] (Collector.to_list c2)

let t_col_07 () =
  let c = Collector.create () in
  List.iter (Collector.report c)
    [ d E301 (s "a.jus" (3, 5) (3, 6)); d E302 (s "a.jus" (3, 2) (3, 3)) ];
  let first = Collector.to_list c in
  Alcotest.check diags "T-COL-07" first (Collector.to_list c)

let t_col_08 () =
  let at l c = d E301 (s "a.jus" (l, c) (l, c + 1)) in
  Alcotest.check diags "T-COL-08"
    [ at 9 1; at 9 9; at 9 10; at 10 1 ]
    (collect [ at 10 1; at 9 1; at 9 10; at 9 9 ])

let t_col_09 () =
  let a = d E301 (s "a.jus" (1, 1) (1, 2))
  and b = d E301 (s "B.jus" (1, 1) (1, 2)) in
  Alcotest.check diags "T-COL-09" [ b; a ] (collect [ a; b ])

let t_col_10 () =
  let c = Collector.create () in
  let a = d E301 (s "a.jus" (5, 1) (5, 2))
  and b = d E201 (s "a.jus" (1, 1) (1, 2)) in
  Collector.report c a;
  Alcotest.check diags "T-COL-10 (primeira leitura)" [ a ] (Collector.to_list c);
  Collector.report c b;
  Alcotest.check diags "T-COL-10 (segunda leitura)" [ b; a ]
    (Collector.to_list c)

(* T-COL-11 (especificação 4.2, DT-040): A começa antes de B, mas termina
   depois; a chave é o início do span. *)
let t_col_11 () =
  let a = d E301 (s "a.jus" (1, 1) (5, 1))
  and b = d E302 (s "a.jus" (2, 1) (2, 2)) in
  Alcotest.check diags "T-COL-11" [ a; b ] (collect [ a; b ])

let () =
  Alcotest.run "Collector"
    [
      ( "ordem",
        [
          Alcotest.test_case "T-COL-01 coletor vazio" `Quick t_col_01;
          Alcotest.test_case "T-COL-02 arquivo, linha, coluna" `Quick t_col_02;
          Alcotest.test_case "T-COL-03 desempate pelo código" `Quick t_col_03;
          Alcotest.test_case "T-COL-04 estabilidade" `Quick t_col_04;
          Alcotest.test_case "T-COL-05 sem deduplicação" `Quick t_col_05;
          Alcotest.test_case "T-COL-06 coletores independentes" `Quick t_col_06;
          Alcotest.test_case "T-COL-07 to_list repetido" `Quick t_col_07;
          Alcotest.test_case "T-COL-08 ordem numérica" `Quick t_col_08;
          Alcotest.test_case "T-COL-09 arquivos por bytes" `Quick t_col_09;
          Alcotest.test_case "T-COL-10 to_list não consome" `Quick t_col_10;
          Alcotest.test_case "T-COL-11 chave pelo início do span" `Quick
            t_col_11;
        ] );
    ]
