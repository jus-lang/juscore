(* Casos T-LOC-01 a T-LOC-09 de specs/M0-testes.md, versão 4 (JC-M0-006). *)

let s file (l1, c1) (l2, c2) =
  {
    Loc.file;
    start = { Loc.line = l1; col = c1 };
    stop = { Loc.line = l2; col = c2 };
  }

let pp_span fmt (x : Loc.span) =
  Format.fprintf fmt "s(%s,%d:%d,%d:%d)" x.file x.start.line x.start.col
    x.stop.line x.stop.col

let span = Alcotest.testable pp_span ( = )
let merge_error = Invalid_argument "Loc.merge"

let t_loc_01 () =
  Alcotest.check span "T-LOC-01"
    (s "a" (1, 1) (1, 10))
    (Loc.merge (s "a" (1, 1) (1, 5)) (s "a" (1, 8) (1, 10)))

let t_loc_02 () =
  let x = s "a" (1, 1) (1, 5) and y = s "a" (1, 8) (1, 10) in
  Alcotest.check span "T-LOC-02" (Loc.merge x y) (Loc.merge y x)

let t_loc_03 () =
  Alcotest.check span "T-LOC-03"
    (s "a" (2, 1) (5, 3))
    (Loc.merge (s "a" (2, 1) (5, 3)) (s "a" (3, 4) (3, 9)))

let t_loc_04 () =
  Alcotest.check span "T-LOC-04"
    (s "a" (1, 10) (2, 3))
    (Loc.merge (s "a" (1, 10) (1, 12)) (s "a" (2, 1) (2, 3)))

let t_loc_05 () =
  Alcotest.check_raises "T-LOC-05" merge_error (fun () ->
      ignore (Loc.merge (s "a" (1, 1) (1, 2)) (s "b" (1, 1) (1, 2))))

let t_loc_06 () =
  let x = s "a" (1, 1) (1, 5) in
  Alcotest.check span "T-LOC-06" x (Loc.merge x x)

let t_loc_07 () =
  let x = s "a" (1, 1) (1, 5)
  and y = s "a" (2, 1) (2, 4)
  and z = s "a" (1, 3) (3, 2) in
  let expected = s "a" (1, 1) (3, 2) in
  Alcotest.check span "T-LOC-07 (esquerda)" expected
    (Loc.merge (Loc.merge x y) z);
  Alcotest.check span "T-LOC-07 (direita)" expected
    (Loc.merge x (Loc.merge y z))

let t_loc_08 () =
  Alcotest.check span "T-LOC-08 (dentro de outro)"
    (s "a" (3, 1) (3, 9))
    (Loc.merge (s "a" (3, 5) (3, 5)) (s "a" (3, 1) (3, 9)));
  Alcotest.check span "T-LOC-08 (dois vazios)"
    (s "a" (3, 5) (3, 7))
    (Loc.merge (s "a" (3, 5) (3, 5)) (s "a" (3, 7) (3, 7)))

let t_loc_09 () =
  Alcotest.check_raises "T-LOC-09" merge_error (fun () ->
      ignore (Loc.merge (s "a.jus" (1, 1) (1, 2)) (s "./a.jus" (1, 1) (1, 2))))

let () =
  Alcotest.run "Loc"
    [
      ( "merge",
        [
          Alcotest.test_case "T-LOC-01 envoltório" `Quick t_loc_01;
          Alcotest.test_case "T-LOC-02 comutatividade" `Quick t_loc_02;
          Alcotest.test_case "T-LOC-03 contenção" `Quick t_loc_03;
          Alcotest.test_case "T-LOC-04 ordem lexicográfica" `Quick t_loc_04;
          Alcotest.test_case "T-LOC-05 arquivos diferentes" `Quick t_loc_05;
          Alcotest.test_case "T-LOC-06 idempotência" `Quick t_loc_06;
          Alcotest.test_case "T-LOC-07 associatividade" `Quick t_loc_07;
          Alcotest.test_case "T-LOC-08 largura zero" `Quick t_loc_08;
          Alcotest.test_case "T-LOC-09 sem normalização" `Quick t_loc_09;
        ] );
    ]
