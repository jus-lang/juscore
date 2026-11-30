(* Casos T-CODE-01 a T-CODE-07 e T-CODE-09 de specs/M0-testes.md, versão 4.1
   (JC-M0-007). T-CODE-08 (explanation) pertence ao M5 (DT-029). *)

(* Oráculo independente (DOI-12): códigos extraídos da definição da linguagem,
   linhas de tabela entre "### 10.3" e "### 10.5" que começam por "| " seguido
   de E, W ou R e três dígitos. Só a biblioteca-padrão.

   Revisão da JC-M0-007 (DT-038):
   - A1: o oráculo é preguiçoso e só é lido por T-CODE-01 e T-CODE-02, para que
     uma falha de leitura não derrube os demais casos;
   - A2: uma linha que começa como código de catálogo ("| " + E, W ou R + um
     dígito), mas não tem exatamente três dígitos seguidos de espaço, "|" ou
     fim de linha, é coletada como malformada e faz T-CODE-01 falhar. A linha
     nunca é ignorada em silêncio;
   - A3: a leitura para em "### 10.5" ou em qualquer título que não seja o
     "### 10.4". *)

let definition = "../../docs/juscore-language-definition.md"
let is_digit c = c >= '0' && c <= '9'

let classify line =
  let n = String.length line in
  let candidate =
    n >= 4
    && line.[0] = '|'
    && line.[1] = ' '
    && (line.[2] = 'E' || line.[2] = 'W' || line.[2] = 'R')
    && is_digit line.[3]
  in
  if not candidate then `Other
  else if
    n >= 6
    && is_digit line.[4]
    && is_digit line.[5]
    && (n = 6 || line.[6] = ' ' || line.[6] = '|')
  then `Code (String.sub line 2 4)
  else `Malformed line

let ends_catalog line =
  String.starts_with ~prefix:"#" line
  && not (String.starts_with ~prefix:"### 10.4" line)

let oracle =
  lazy
    (let lines =
       In_channel.with_open_text definition In_channel.input_all
       |> String.split_on_char '\n'
     in
     let rec scan inside codes bad = function
       | [] -> (List.rev codes, List.rev bad)
       | l :: rest ->
           if inside && ends_catalog l then (List.rev codes, List.rev bad)
           else if String.starts_with ~prefix:"### 10.3" l then
             scan true codes bad rest
           else if inside then
             match classify l with
             | `Code c -> scan inside (c :: codes) bad rest
             | `Malformed m -> scan inside codes (m :: bad) rest
             | `Other -> scan inside codes bad rest
           else scan inside codes bad rest
     in
     scan false [] [] lines)

let oracle_codes () = fst (Lazy.force oracle)
let oracle_malformed () = snd (Lazy.force oracle)
let set l = List.sort_uniq String.compare l
let impl = List.map Code.to_string Code.all
let strings = Alcotest.(list string)

let pp_severity fmt = function
  | `Error -> Format.pp_print_string fmt "`Error"
  | `Warning -> Format.pp_print_string fmt "`Warning"

let severity = Alcotest.testable pp_severity ( = )
let prefix c = (Code.to_string c).[0]

let t_code_01 () =
  Alcotest.check strings "T-CODE-01 linhas de catálogo malformadas" []
    (oracle_malformed ());
  let o = set (oracle_codes ()) and i = set impl in
  let missing = List.filter (fun c -> not (List.mem c i)) o in
  let extra = List.filter (fun c -> not (List.mem c o)) i in
  Alcotest.check strings "T-CODE-01 códigos faltantes em Code.all" [] missing;
  Alcotest.check strings "T-CODE-01 códigos sobrando em Code.all" [] extra

let t_code_02 () =
  Alcotest.(check int)
    "T-CODE-02 cardinalidade do oráculo" 46
    (List.length (set (oracle_codes ())))

let t_code_03 () =
  Alcotest.(check int)
    "T-CODE-03 sem duplicatas em Code.all"
    (List.length (set impl))
    (List.length Code.all)

let t_code_04 () =
  List.iter
    (fun s ->
      let ok =
        String.length s = 4
        && (s.[0] = 'E' || s.[0] = 'W' || s.[0] = 'R')
        && is_digit s.[1]
        && is_digit s.[2]
        && is_digit s.[3]
      in
      Alcotest.(check bool) ("T-CODE-04 formato de " ^ s) true ok)
    impl

let check_prefix_severity id p expected =
  List.iter
    (fun c ->
      if prefix c = p then
        Alcotest.check severity
          (id ^ " " ^ Code.to_string c)
          expected (Code.severity c))
    Code.all

let t_code_05 () = check_prefix_severity "T-CODE-05" 'E' `Error

let t_code_06 () =
  check_prefix_severity "T-CODE-06" 'W' `Warning;
  Alcotest.check strings "T-CODE-06 os W são exatamente W402, W602, W603"
    [ "W402"; "W602"; "W603" ]
    (set (List.filter (fun s -> s.[0] = 'W') impl))

let t_code_07 () =
  List.iter
    (fun c ->
      Alcotest.check severity
        ("T-CODE-07 " ^ Code.to_string c)
        `Error (Code.severity c))
    Code.[ R001; R002; R003; R004; R005; R006; R007 ]

(* T-CODE-09: completude do tipo. O match abaixo, sem curinga, deixa de
   compilar (aviso 8 é erro no perfil dev) se Code.t ganhar um construtor. *)
let exhaustive : Code.t -> unit = function
  | E001 | E002 | E003 | E004 | E005 | E101 | E102 | E103 | E201 | E202 | E203
  | E204 | E205 | E206 | E207 | E208 | E209 | E210 | E211 | E301 | E302 | E303
  | E304 | E305 | E306 | E307 | E309 | E311 | E401 | W402 | E403 | E404 | E405
  | E501 | E502 | E504 | E601 | W602 | W603 | R001 | R002 | R003 | R004 | R005
  | R006 | R007 ->
      ()

let constructors : Code.t list =
  [
    E001;
    E002;
    E003;
    E004;
    E005;
    E101;
    E102;
    E103;
    E201;
    E202;
    E203;
    E204;
    E205;
    E206;
    E207;
    E208;
    E209;
    E210;
    E211;
    E301;
    E302;
    E303;
    E304;
    E305;
    E306;
    E307;
    E309;
    E311;
    E401;
    W402;
    E403;
    E404;
    E405;
    E501;
    E502;
    E504;
    E601;
    W602;
    W603;
    R001;
    R002;
    R003;
    R004;
    R005;
    R006;
    R007;
  ]

let t_code_09 () =
  List.iter exhaustive constructors;
  Alcotest.(check int)
    "T-CODE-09 lista literal com 46 construtores" 46 (List.length constructors);
  List.iter
    (fun c ->
      Alcotest.(check bool)
        ("T-CODE-09 " ^ Code.to_string c ^ " pertence a Code.all")
        true (List.mem c Code.all))
    constructors

let () =
  Alcotest.run "Code"
    [
      ( "catalogo",
        [
          Alcotest.test_case "T-CODE-01 completude contra a definição" `Quick
            t_code_01;
          Alcotest.test_case "T-CODE-02 sanidade do oráculo" `Quick t_code_02;
          Alcotest.test_case "T-CODE-03 sem duplicatas" `Quick t_code_03;
          Alcotest.test_case "T-CODE-04 formato de to_string" `Quick t_code_04;
          Alcotest.test_case "T-CODE-05 severidade dos E" `Quick t_code_05;
          Alcotest.test_case "T-CODE-06 severidade dos W" `Quick t_code_06;
          Alcotest.test_case "T-CODE-07 severidade dos R" `Quick t_code_07;
          Alcotest.test_case "T-CODE-09 completude do tipo" `Quick t_code_09;
        ] );
    ]
