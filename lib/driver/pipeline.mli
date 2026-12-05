(** The driver's façade for the command-line interface (architecture §4 and §7;
    DT-022). The executable [jus] reaches the libraries only through this module
    (DT-019). Milestone M0 exposes the versions and the renderer names;
    milestone M1 adds [jus ast --json] and [jus check] (DT-052, I10; M1-03,
    DT-073). Later milestones add [jus run]. *)

val tool_version : string
(** Version of the [jus] tool. *)

val definition_version : string
(** Version of the language definition implemented. *)

val architecture_version : string
(** Version of the implementation architecture implemented: the version of the
    architecture document present in the repository ([docs/]). Updated when that
    document changes. *)

val renderer_names : string list
(** Names of the available diagnostic renderers, in the order of {!Render.all},
    from which the list is derived. *)

(** {1 [jus ast] and [jus check]}

    The functions below never print and never raise. Their result is what the
    command writes on the standard output and on the standard error, and its
    exit code (architecture §7): 0 on success, 1 when the contract has errors, 3
    on usage errors and internal errors. Paths are used exactly as received, in
    the output and in the diagnostics (DT-028); the extension [.jus] is not
    checked (Q-M1-10).

    {b Usage errors} (code 3, standard output empty, one short line on the
    standard error):
    - [jus: the file name is not valid UTF-8] (M1-02, checked before any access
      to the file);
    - [jus: cannot read '<path>': no such file or directory], or the system's
      reason for any other failure to read;
    - [jus: '<path>' is a directory];
    - [jus: unknown renderer '<name>'].

    {b Internal error} (code 3):
    [jus: internal error: the input is too deeply nested], when a tree too deep
    for the stack makes a recursive pass fail (DT-095).

    The texts are provisional, like the other messages of the tool. *)

type output = { stdout : string; stderr : string; code : int }
(** What a command writes and its exit code. *)

val valid_path : string -> bool
(** [valid_path p] is [true] when [p] is valid UTF-8 (M1-02). *)

val ast_source : path:string -> string -> output
(** [ast_source ~path source] is [jus ast path --json] for a file whose content
    is [source]. Only the lexer and the parser run. Without errors: the JSON of
    {!Ast_json.to_string} on the standard output, code 0. With a lexical or
    syntax error: nothing on the standard output, the diagnostic in the [human]
    renderer on the standard error, code 1 (M1-03). *)

val check_source : diagnostics:string -> path:string -> string -> output
(** [check_source ~diagnostics ~path source] is
    [jus check path --diagnostics=<diagnostics>] for a file whose content is
    [source]. It runs the phases that exist (in M1, the lexer and the parser)
    and writes the diagnostics on the standard output, in the renderer named
    [diagnostics] (one of {!renderer_names}). Code 1 if there is an error, 0
    otherwise; without diagnostics, the [human] renderer writes nothing and the
    [json] renderer writes [[]] (M1-03). *)

val ast_file : path:string -> output
(** [ast_file ~path] checks the path, reads the file in binary mode and returns
    [ast_source ~path content], or a usage error. *)

val check_file : diagnostics:string -> path:string -> output
(** [check_file ~diagnostics ~path] checks the renderer name, then the path,
    reads the file in binary mode and returns
    [check_source ~diagnostics ~path content], or a usage error. An unknown
    renderer is reported before any access to the file. *)
