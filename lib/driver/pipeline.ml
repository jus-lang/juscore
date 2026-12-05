let tool_version = "0.1.0-dev"
let definition_version = "0.1-draft4"
let architecture_version = "0.1-draft6"
let renderer_names = List.map (fun (r : Render.renderer) -> r.name) Render.all

(* jus ast and jus check (milestone M1). The interface and the messages are in
   pipeline.mli. The functions build their result and never print; only
   [read_then] touches the file system. *)

type output = { stdout : string; stderr : string; code : int }

let valid_path = String.is_valid_utf_8
let usage message = { stdout = ""; stderr = "jus: " ^ message ^ "\n"; code = 3 }

let internal_error =
  {
    stdout = "";
    stderr = "jus: internal error: the input is too deeply nested\n";
    code = 3;
  }

(* The text of the file, for the renderers that show the source. *)
let sources ~path source file =
  if String.equal file path then Some source else None

let collect diagnostics =
  let c = Collector.create () in
  List.iter (Collector.report c) diagnostics;
  Collector.to_list c

let has_error =
  List.exists (fun (d : Diagnostic.t) -> Code.severity d.code = `Error)

let ast_source ~path source =
  try
    match Parse.parse_program ~file:path source with
    | Ok program ->
        { stdout = Ast_json.to_string program; stderr = ""; code = 0 }
    | Error diagnostics ->
        {
          stdout = "";
          stderr =
            Render_human.render ~sources:(sources ~path source)
              (collect diagnostics);
          code = 1;
        }
  with Stack_overflow -> internal_error

let unknown_renderer name = usage (Printf.sprintf "unknown renderer '%s'" name)

let check_source ~diagnostics ~path source =
  match Render.find diagnostics with
  | None -> unknown_renderer diagnostics
  | Some renderer -> (
      try
        let found =
          match Parse.parse_program ~file:path source with
          | Ok _ -> []
          | Error ds -> collect ds
        in
        {
          stdout = renderer.render ~sources:(sources ~path source) found;
          stderr = "";
          code = (if has_error found then 1 else 0);
        }
      with Stack_overflow -> internal_error)

(* The reason of a [Sys_error], without the file name that OCaml puts in
   front of it, and starting in lowercase: "No such file or directory". *)
let reason ~path message =
  let prefix = path ^ ": " in
  let n = String.length prefix in
  let r =
    if String.length message >= n && String.sub message 0 n = prefix then
      String.sub message n (String.length message - n)
    else message
  in
  String.uncapitalize_ascii r

(* [Sys.is_directory] raises [Sys_error] when the path does not exist, also
   when the file disappears after an earlier check (DT-098, A3); the read
   below then reports the reason. *)
let is_directory path = try Sys.is_directory path with Sys_error _ -> false

(* Checks the path (M1-02: before any access to the file), reads the file in
   binary mode, and gives its content to [k]. *)
let read_then ~path k =
  if not (valid_path path) then usage "the file name is not valid UTF-8"
  else if is_directory path then
    usage (Printf.sprintf "'%s' is a directory" path)
  else
    match In_channel.with_open_bin path In_channel.input_all with
    | source -> k source
    | exception Sys_error message ->
        usage
          (Printf.sprintf "cannot read '%s': %s" path (reason ~path message))

let ast_file ~path = read_then ~path (ast_source ~path)

(* The renderer is checked before the file is read (DT-098, A4); the check
   does not touch the file, so M1-02 still holds. [check_source] checks it
   again, for the callers that do not go through [check_file]. *)
let check_file ~diagnostics ~path =
  match Render.find diagnostics with
  | None -> unknown_renderer diagnostics
  | Some _ -> read_then ~path (check_source ~diagnostics ~path)
