(* Caso T-PIPE-01 de specs/M0-testes.md, versão 4.5 (JC-M0-011), e casos
   T-PIPE-02 a 04 de specs/M1-testes.md, versão 1.9 (JC-M1-008). A V-18 exige,
   além disso, que renderer_names seja derivado de Render.all no código. *)

let t_pipe_01 () =
  Alcotest.(check (list string))
    "T-PIPE-01"
    (List.map (fun (r : Render.renderer) -> r.name) Render.all)
    Pipeline.renderer_names

let pp_output fmt (o : Pipeline.output) =
  Format.fprintf fmt "{stdout=%S; stderr=%S; code=%d}" o.stdout o.stderr o.code

let output = Alcotest.testable pp_output ( = )
let out stdout stderr code = { Pipeline.stdout; stderr; code }

(* T-PIPE-02: os T-CLI-17, 21 e 22 pela API, sem E/S. *)
let t_pipe_02 () =
  Alcotest.check output "T-PIPE-02 (T-CLI-17)"
    (out
       "{\"file\":\"hdr.jus\",\"contract\":{\"name\":\"C\",\"span\":{\"start\":{\"line\":1,\"col\":10},\"end\":{\"line\":1,\"col\":11}}},\"decls\":[]}\n"
       "" 0)
    (Pipeline.ast_source ~path:"hdr.jus" "contract C\n");
  let ok =
    "contract C\n\
     structure Storage where end\n\
     entry e() := { ops := [], storage := storage }\n"
  in
  Alcotest.check output "T-PIPE-02 (T-CLI-21, human)" (out "" "" 0)
    (Pipeline.check_source ~diagnostics:"human" ~path:"ok.jus" ok);
  Alcotest.check output "T-PIPE-02 (T-CLI-21, json)" (out "[]\n" "" 0)
    (Pipeline.check_source ~diagnostics:"json" ~path:"ok.jus" ok);
  Alcotest.check output "T-PIPE-02 (T-CLI-22)"
    (out
       "error[E101]: unexpected ')'; expected one of: expression\n\
       \  --> bad.jus:2:14\n"
       "" 1)
    (Pipeline.check_source ~diagnostics:"human" ~path:"bad.jus"
       "contract C\nentry e() := )\n")

(* T-PIPE-03: validação do caminho, antes de qualquer leitura. *)
let not_utf8 = out "" "jus: the file name is not valid UTF-8\n" 3

let t_pipe_03 () =
  Alcotest.(check bool)
    "T-PIPE-03 a\\xFF" false
    (Pipeline.valid_path "a\xFF.jus");
  Alcotest.(check bool)
    "T-PIPE-03 a\\xC0\\x80" false
    (Pipeline.valid_path "a\xC0\x80.jus");
  Alcotest.(check bool) "T-PIPE-03 dir/é" true (Pipeline.valid_path "dir/é.jus");
  (* O arquivo não existe: a mensagem do caminho inválido, e não a de leitura,
     mostra que o caminho é rejeitado antes de qualquer acesso. *)
  Alcotest.check output "T-PIPE-03 check" not_utf8
    (Pipeline.check_file ~diagnostics:"human" ~path:"a\xFF.jus");
  Alcotest.check output "T-PIPE-03 ast" not_utf8
    (Pipeline.ast_file ~path:"a\xC0\x80.jus")

(* T-PIPE-04: as mensagens dos erros de uso (DT-098). O último caso mostra que
   o renderizador é conferido antes da leitura do arquivo. *)
let t_pipe_04 () =
  let missing =
    out "" "jus: cannot read 'nao-existe.jus': no such file or directory\n" 3
  in
  let unknown = out "" "jus: unknown renderer 'nao-existe'\n" 3 in
  Alcotest.check output "T-PIPE-04 check, inexistente" missing
    (Pipeline.check_file ~diagnostics:"human" ~path:"nao-existe.jus");
  Alcotest.check output "T-PIPE-04 ast, inexistente" missing
    (Pipeline.ast_file ~path:"nao-existe.jus");
  Alcotest.check output "T-PIPE-04 diretório"
    (out "" "jus: '.' is a directory\n" 3)
    (Pipeline.check_file ~diagnostics:"human" ~path:".");
  Alcotest.check output "T-PIPE-04 renderizador, source" unknown
    (Pipeline.check_source ~diagnostics:"nao-existe" ~path:"ok.jus"
       "contract C\n");
  Alcotest.check output "T-PIPE-04 renderizador antes da leitura" unknown
    (Pipeline.check_file ~diagnostics:"nao-existe" ~path:"nao-existe.jus")

let () =
  Alcotest.run "Pipeline"
    [
      ( "pipeline",
        [
          Alcotest.test_case "T-PIPE-01 coerência com Render.all" `Quick
            t_pipe_01;
          Alcotest.test_case "T-PIPE-02 ast e check sem E/S" `Quick t_pipe_02;
          Alcotest.test_case "T-PIPE-03 caminho que não é UTF-8" `Quick
            t_pipe_03;
          Alcotest.test_case "T-PIPE-04 mensagens dos erros de uso" `Quick
            t_pipe_04;
        ] );
    ]
