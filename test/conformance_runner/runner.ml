(* The runner of the conformance cases (architecture §9.2 and §9.3; CONF-01,
   DT-052; task JC-M1-009, interface approved in DT-102).

   It is a black box: it runs [jus check <case> --diagnostics=json] as a
   process and reads only [code] and [span.start] of each diagnostic. A case
   passes when the set of pairs (code, line:column) produced by jus is the set
   of its [-- expect:] lines, and the exit code of jus agrees with it (1 if
   some code is an error, 0 otherwise; architecture §7).

   Usage:
   {v
   runner [--jus <exe>] --phases <list> <root>
   runner [--jus <exe>] --contracts <dir>
   v}
   [<exe>] is run through the shell: a name without [/] is looked up in the
   PATH, not in the current directory (default: [jus]).
   Exit codes: 0 if every case passes; 1 if some case fails or is malformed,
   or the directories are not organised as expected; 2 on usage and
   infrastructure errors. The report, on the standard output, is
   deterministic: one entry per path, in [String.compare] order. *)

let known_phases = [ "lexical"; "syntax"; "declare"; "types"; "runtime" ]

let usage =
  "usage: runner [--jus <exe>] (--phases <list> <root> | --contracts <dir>)"

(* {1 Expectations} *)

(* A pair (code, line, column). Sets are sorted lists without duplicates, in
   the order of the collector: line, column, code. *)
type pair = { code : string; line : int; col : int }

let compare_pair a b =
  match Int.compare a.line b.line with
  | 0 -> (
      match Int.compare a.col b.col with
      | 0 -> String.compare a.code b.code
      | c -> c)
  | c -> c

let set pairs = List.sort_uniq compare_pair pairs

let show_set = function
  | [] -> "ok"
  | pairs ->
      String.concat ", "
        (List.map
           (fun p -> Printf.sprintf "%s %d:%d" p.code p.line p.col)
           pairs)

let is_digit c = c >= '0' && c <= '9'
let all_digits s = String.for_all is_digit s

(* A line or column: 1 to 9 decimal digits, no sign, no leading zero. *)
let number s =
  let n = String.length s in
  if n >= 1 && n <= 9 && all_digits s && s.[0] <> '0' then
    Some (int_of_string s)
  else None

(* A code: E, W or R and three digits. The catalogue is not consulted. *)
let valid_code s =
  String.length s = 4
  && (s.[0] = 'E' || s.[0] = 'W' || s.[0] = 'R')
  && all_digits (String.sub s 1 3)

type expectation = Ok_marker | Pair of pair

let prefix = "-- expect:"
let starts_with ~prefix s = String.starts_with ~prefix s

(* [rest] is what follows [-- expect:]: exactly [" ok"] or
   [" <code> <line>:<col>"]. *)
let parse_expectation rest =
  if rest = " ok" then Some Ok_marker
  else
    match String.split_on_char ' ' rest with
    | [ ""; code; position ] when valid_code code -> (
        match String.split_on_char ':' position with
        | [ l; c ] -> (
            match (number l, number c) with
            | Some line, Some col -> Some (Pair { code; line; col })
            | _ -> None)
        | _ -> None)
    | _ -> None

let bom = "\xEF\xBB\xBF"

let without_cr line =
  let n = String.length line in
  if n > 0 && line.[n - 1] = '\r' then String.sub line 0 (n - 1) else line

(* The lines of the header: the consecutive lines, from the first one, that
   start with [-- expect:], after removing the BOM at the start of the file
   and the [\r] at the end of each line. *)
let header text =
  let text =
    if starts_with ~prefix:bom text then
      String.sub text 3 (String.length text - 3)
    else text
  in
  let rec take n acc = function
    | line :: rest when starts_with ~prefix line ->
        take (n + 1) ((n, line) :: acc) rest
    | _ -> List.rev acc
  in
  take 1 [] (List.map without_cr (String.split_on_char '\n' text))

(* The expected set of a case, or the reason why the case is malformed. *)
let expectations text =
  let lines = header text in
  if lines = [] then Error "no '-- expect:' line"
  else
    let rec parse acc = function
      | [] -> Ok (List.rev acc)
      | (n, line) :: rest -> (
          let p = String.length prefix in
          match
            parse_expectation (String.sub line p (String.length line - p))
          with
          | Some e -> parse (e :: acc) rest
          | None -> Error (Printf.sprintf "line %d: invalid expectation" n))
    in
    match parse [] lines with
    | Error _ as e -> e
    | Ok es ->
        let pairs =
          List.filter_map (function Pair p -> Some p | _ -> None) es
        in
        if List.mem Ok_marker es && pairs <> [] then
          Error "'ok' together with other expectations"
        else Ok (set pairs)

(* {1 Running jus} *)

let read_file path = In_channel.with_open_bin path In_channel.input_all

(* Runs [jus] with [args], the standard output and the standard error in
   temporary files, which are removed afterwards. *)
let run jus args =
  let out = Filename.temp_file "runner" ".out" in
  let err = Filename.temp_file "runner" ".err" in
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun f -> try Sys.remove f with Sys_error _ -> ())
        [ out; err ])
    (fun () ->
      let code =
        Sys.command (Filename.quote_command jus args ~stdout:out ~stderr:err)
      in
      (code, read_file out, read_file err))

(* The first line of a text, with the control bytes written as [\xHH], so
   that the report never carries them raw. *)
let first_line text =
  let line =
    match String.index_opt text '\n' with
    | Some i -> String.sub text 0 i
    | None -> text
  in
  let b = Buffer.create (String.length line) in
  String.iter
    (fun c ->
      if Char.code c < 0x20 || Char.code c = 0x7F then
        Buffer.add_string b (Printf.sprintf "\\x%02x" (Char.code c))
      else Buffer.add_char b c)
    line;
  Buffer.contents b

(* The pairs of the JSON written by [jus check --diagnostics=json]: a list of
   objects with [code] (a string) and [span.start.line] and [span.start.col]
   (integers). Any other shape is [None]. *)
let pairs_of_json text =
  let field name = function
    | `Assoc fields -> List.assoc_opt name fields
    | _ -> None
  in
  let pair d =
    let start = Option.bind (field "span" d) (field "start") in
    match
      ( field "code" d,
        Option.bind start (field "line"),
        Option.bind start (field "col") )
    with
    | Some (`String code), Some (`Int line), Some (`Int col)
      when valid_code code ->
        Some { code; line; col }
    | _ -> None
  in
  (* Every element must be a well-formed diagnostic: one bad element makes
     the whole output invalid, instead of being dropped. *)
  let rec all acc = function
    | [] -> Some (List.rev acc)
    | d :: rest -> (
        match pair d with Some p -> all (p :: acc) rest | None -> None)
  in
  match Yojson.Safe.from_string text with
  | `List ds -> all [] ds
  | _ -> None
  | exception Yojson.Json_error _ -> None

type outcome =
  | Pass
  | Fail_reason of string
  | Fail_sets of pair list * pair list
  | Malformed of string
  | Disorder of string

(* Runs one case whose expected set is [expected]. *)
let check ~jus ~path expected =
  let code, out, err = run jus [ "check"; path; "--diagnostics=json" ] in
  if code <> 0 && code <> 1 then
    Fail_reason
      (match first_line err with
      | "" -> Printf.sprintf "jus exited with %d" code
      | line -> Printf.sprintf "jus exited with %d: %s" code line)
  else
    match pairs_of_json out with
    | None -> Fail_reason "invalid output from jus"
    | Some ps -> (
        (* E and R codes are errors, W codes are warnings, as in
           [Code.severity]; [valid_code] guarantees the first letter. *)
        let has_error =
          List.exists (fun p -> p.code.[0] = 'E' || p.code.[0] = 'R') ps
        in
        match (code, has_error) with
        | 0, true -> Fail_reason "jus exited with 0 but reported errors"
        | 1, false -> Fail_reason "jus exited with 1 but reported no errors"
        | _ ->
            let produced = set ps in
            if List.equal (fun a b -> compare_pair a b = 0) expected produced
            then Pass
            else Fail_sets (expected, produced))

(* {1 Directories} *)

let is_directory path = try Sys.is_directory path with Sys_error _ -> false

let sorted_entries dir =
  List.sort String.compare (Array.to_list (Sys.readdir dir))

(* The reason of a [Sys_error], without the file name that OCaml puts in
   front of it, and starting in lowercase: "permission denied". *)
let reason ~path message =
  let prefix = path ^ ": " in
  let r =
    if starts_with ~prefix message then
      String.sub message (String.length prefix)
        (String.length message - String.length prefix)
    else message
  in
  String.uncapitalize_ascii r

(* A case of a phase: its expectations are read from the file. A file that
   cannot be read is reported with its path, and the run goes on (DT-103,
   H3). *)
let phase_case ~jus path =
  match read_file path with
  | exception Sys_error message ->
      Disorder ("cannot read the file: " ^ reason ~path message)
  | text -> (
      match expectations text with
      | Error reason -> Malformed reason
      | Ok expected -> check ~jus ~path expected)

(* The entries of the report for the phases mode, with their keys (paths
   relative to the root). *)
let phases_report ~jus ~phases root =
  let entries = sorted_entries root in
  let organisation =
    List.filter_map
      (fun e ->
        if List.mem e known_phases && is_directory (Filename.concat root e) then
          None
        else Some (e, Disorder "not a phase directory"))
      entries
  in
  let phase p =
    let dir = Filename.concat root p in
    if not (Sys.file_exists dir) then
      [ (p, Disorder "missing phase directory") ]
    else if not (is_directory dir) then []
    else
      List.map
        (fun f ->
          let key = p ^ "/" ^ f and path = Filename.concat dir f in
          if is_directory path then (key, Disorder "subdirectory inside a phase")
          else if not (Filename.check_suffix f ".jus") then
            (key, Disorder "not a .jus file")
          else (key, phase_case ~jus path))
        (sorted_entries dir)
  in
  organisation @ List.concat_map phase phases

(* The entries of the report for the contracts mode: every [*.jus] file must
   check without diagnostics; [*.scenario] files are left for milestone M4. *)
let contracts_report ~jus dir =
  List.filter_map
    (fun f ->
      let path = Filename.concat dir f in
      if is_directory path then
        Some (f, Disorder "subdirectory in the contracts directory")
      else if Filename.check_suffix f ".scenario" then None
      else if Filename.check_suffix f ".jus" then Some (f, check ~jus ~path [])
      else Some (f, Disorder "not a .jus file"))
    (sorted_entries dir)

(* {1 Report} *)

let print_entry (key, outcome) =
  match outcome with
  | Pass -> Printf.printf "PASS %s\n" key
  | Fail_reason r -> Printf.printf "FAIL %s: %s\n" key r
  | Fail_sets (expected, produced) ->
      Printf.printf "FAIL %s\n  expected: %s\n  produced: %s\n" key
        (show_set expected) (show_set produced)
  | Malformed r -> Printf.printf "MALFORMED %s: %s\n" key r
  | Disorder r -> Printf.printf "ERROR %s: %s\n" key r

(* Prints the report and returns the exit code. *)
let report entries =
  let entries =
    List.stable_sort (fun (a, _) (b, _) -> String.compare a b) entries
  in
  List.iter print_entry entries;
  let count f = List.length (List.filter (fun (_, o) -> f o) entries) in
  let passed = count (function Pass -> true | _ -> false) in
  let failed =
    count (function Fail_reason _ | Fail_sets _ -> true | _ -> false)
  in
  let malformed = count (function Malformed _ -> true | _ -> false) in
  let errors = count (function Disorder _ -> true | _ -> false) in
  let cases = passed + failed + malformed in
  let errors =
    if cases = 0 then (
      print_endline "ERROR: no case was run";
      errors + 1)
    else errors
  in
  Printf.printf "cases=%d passed=%d failed=%d malformed=%d errors=%d\n" cases
    passed failed malformed errors;
  if failed + malformed + errors = 0 then 0 else 1

(* {1 Command line} *)

type mode = Phases of string list * string | Contracts of string

(* The active phases, in the order given, or the usage error. *)
let parse_phases list =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | p :: rest ->
        if not (List.mem p known_phases) then
          Error (Printf.sprintf "unknown phase '%s'" p)
        else if p = "runtime" then
          Error "phase 'runtime' is not supported before milestone M4"
        else if List.mem p acc then
          Error (Printf.sprintf "phase '%s' given twice" p)
        else go (p :: acc) rest
  in
  go [] (String.split_on_char ',' list)

let parse_args args =
  let rec go jus phases contracts root = function
    | "--jus" :: v :: rest when jus = None ->
        go (Some v) phases contracts root rest
    | "--phases" :: v :: rest when phases = None ->
        go jus (Some v) contracts root rest
    | "--contracts" :: v :: rest when contracts = None ->
        go jus phases (Some v) root rest
    | x :: rest when root = None && not (starts_with ~prefix:"-" x) ->
        go jus phases contracts (Some x) rest
    | _ :: _ -> Error usage
    | [] -> (
        let jus = Option.value jus ~default:"jus" in
        match (phases, contracts, root) with
        | Some list, None, Some root ->
            Result.map (fun ps -> (jus, Phases (ps, root))) (parse_phases list)
        | None, Some dir, None -> Ok (jus, Contracts dir)
        | _ -> Error usage)
  in
  go None None None None args

(* Checks the directory and that [<jus> version] exits with 0, before any
   case is run. *)
let preflight jus dir =
  if not (is_directory dir) then
    Error (Printf.sprintf "'%s' is not a directory" dir)
  else
    let command =
      Filename.quote_command jus [ "version" ] ~stdout:Filename.null
        ~stderr:Filename.null
    in
    if Sys.command command = 0 then Ok ()
    else Error (Printf.sprintf "'%s version' did not exit with 0" jus)

let main args =
  let result =
    Result.bind (parse_args args) (fun (jus, mode) ->
        let dir =
          match mode with Phases (_, root) -> root | Contracts d -> d
        in
        Result.map (fun () -> (jus, mode)) (preflight jus dir))
  in
  match result with
  | Error message ->
      prerr_endline ("runner: " ^ message);
      2
  | Ok (jus, Phases (phases, root)) -> report (phases_report ~jus ~phases root)
  | Ok (jus, Contracts dir) -> report (contracts_report ~jus dir)

(* Any other failure is an infrastructure error, code 2, with a short line
   instead of the runtime's text (DT-103, H4). *)
let () =
  let code =
    try main (List.tl (Array.to_list Sys.argv)) with
    | Sys_error message ->
        prerr_endline ("runner: " ^ message);
        2
    | e ->
        prerr_endline ("runner: internal error: " ^ Printexc.to_string e);
        2
  in
  exit code
