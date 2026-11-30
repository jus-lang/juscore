(* Caso T-PIPE-01 de specs/M0-testes.md, versão 4.5 (JC-M0-011). A V-18 exige,
   além disso, que renderer_names seja derivado de Render.all no código. *)

let t_pipe_01 () =
  Alcotest.(check (list string))
    "T-PIPE-01"
    (List.map (fun (r : Render.renderer) -> r.name) Render.all)
    Pipeline.renderer_names

let () =
  Alcotest.run "Pipeline"
    [
      ( "pipeline",
        [
          Alcotest.test_case "T-PIPE-01 coerência com Render.all" `Quick
            t_pipe_01;
        ] );
    ]
