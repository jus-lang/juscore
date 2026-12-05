(* The jus command line (architecture §7, §11.1): [jus version] and
   [jus diagnostics --list] (milestone M0), [jus ast --json] and [jus check]
   (milestone M1). Exit codes: 0 on success, 1 when the contract has errors
   ([ast] and [check]), 3 on usage or internal errors (every Cmdliner error is
   mapped to 3, and so is a failure to write the standard output).

   A pipe closed by the reader (for example [jus version | head -c0]) ends the
   process with SIGPIPE (shell status 141). This is deliberate: it is the usual
   behaviour of Unix command-line tools, and the experiment harness always
   reads the whole output. *)

open Cmdliner

(* The exit codes documented in the help of every command, instead of the
   Cmdliner defaults (123, 124, 125), which jus never returns: 0 and 3 for the
   commands that do not read a contract; 0, 1 and 3 for the others. *)
let success = Cmd.Exit.info 0 ~doc:"on success."
let errors = Cmd.Exit.info 1 ~doc:"when the contract has errors."
let usage = Cmd.Exit.info 3 ~doc:"on usage errors and internal errors."
let exits = [ success; usage ]
let exits_with_errors = [ success; errors; usage ]

(* Writes what a command of the pipeline produced and returns its exit code. An
   output larger than the channel's buffer is written here, and not only by
   [flush_stdout]: a failure to write it is handled in the same way, code 3
   (DT-098, A1), instead of escaping to Cmdliner. *)
let emit (o : Pipeline.output) =
  match print_string o.stdout with
  | () ->
      prerr_string o.stderr;
      o.code
  | exception Sys_error _ ->
      close_out_noerr stdout;
      3

let file =
  Arg.(
    required
    & pos 0 (some string) None
    & info [] ~docv:"FILE" ~doc:"The contract file.")

let ast_cmd =
  let json =
    Arg.(
      value & flag & info [ "json" ] ~doc:"Write the tree in JSON (required).")
  in
  let run json path =
    if json then `Ok (emit (Pipeline.ast_file ~path))
    else `Error (true, "the option --json is required")
  in
  let doc = "Write the syntax tree of a contract in JSON." in
  Cmd.v
    (Cmd.info "ast" ~doc ~exits:exits_with_errors)
    Term.(ret (const run $ json $ file))

let check_cmd =
  let diagnostics =
    let names = List.map (fun n -> (n, n)) Pipeline.renderer_names in
    Arg.(
      value
      & opt (enum names) "human"
      & info [ "diagnostics" ] ~docv:"NAME"
          ~doc:"The renderer of the diagnostics (see jus diagnostics --list).")
  in
  let run diagnostics path = emit (Pipeline.check_file ~diagnostics ~path) in
  let doc = "Check a contract and write its diagnostics." in
  Cmd.v
    (Cmd.info "check" ~doc ~exits:exits_with_errors)
    Term.(const run $ diagnostics $ file)

let version_cmd =
  let run () =
    print_string
      (String.concat ""
         [
           "jus ";
           Pipeline.tool_version;
           "\n";
           "language definition ";
           Pipeline.definition_version;
           "\n";
           "implementation architecture ";
           Pipeline.architecture_version;
           "\n";
         ]);
    0
  in
  let doc =
    "Show the tool version and the versions of the language definition and of \
     the implementation architecture it implements."
  in
  Cmd.v (Cmd.info "version" ~doc ~exits) Term.(const run $ const ())

let diagnostics_cmd =
  let list =
    Arg.(value & flag & info [ "list" ] ~doc:"List the available renderers.")
  in
  let run list =
    if list then (
      List.iter print_endline Pipeline.renderer_names;
      `Ok 0)
    else `Error (true, "the option --list is required")
  in
  let doc = "Information about the diagnostic renderers." in
  Cmd.v (Cmd.info "diagnostics" ~doc ~exits) Term.(ret (const run $ list))

let main =
  let doc = "The JusCore tool." in
  Cmd.group
    (Cmd.info "jus" ~doc ~exits:exits_with_errors)
    [ ast_cmd; check_cmd; diagnostics_cmd; version_cmd ]

(* Flushes the standard output before [exit]. If the write fails, the channel
   is closed without raising, so that [exit] does not try to write again and
   end the process with the runtime's code 2 (a failed scenario expectation in
   §7); the failure is an internal error, code 3. *)
let flush_stdout code =
  match flush stdout with
  | () -> code
  | exception Sys_error _ ->
      close_out_noerr stdout;
      3

let () =
  exit
    (flush_stdout
       (match Cmd.eval_value main with
       | Ok (`Ok code) -> code
       | Ok (`Help | `Version) -> 0
       | Error (`Parse | `Term | `Exn) -> 3))
