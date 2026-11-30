(* The jus command line of milestone M0 (architecture §7, §11.1): only
   [jus version] and [jus diagnostics --list]. Exit codes: 0 on success, 3 on
   usage or internal errors (every Cmdliner error is mapped to 3, and so is a
   failure to write the standard output).

   A pipe closed by the reader (for example [jus version | head -c0]) ends the
   process with SIGPIPE (shell status 141). This is deliberate: it is the usual
   behaviour of Unix command-line tools, and the experiment harness always
   reads the whole output. *)

open Cmdliner

(* The exit codes documented in the help of every command, instead of the
   Cmdliner defaults (123, 124, 125), which jus never returns. *)
let exits =
  [
    Cmd.Exit.info 0 ~doc:"on success.";
    Cmd.Exit.info 3 ~doc:"on usage errors and internal errors.";
  ]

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
  Cmd.group (Cmd.info "jus" ~doc ~exits) [ version_cmd; diagnostics_cmd ]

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
