(** The driver's façade for the command-line interface of milestone M0
    (architecture §4; DT-022). The executable [jus] reaches the libraries only
    through this module (DT-019). Later milestones add the pipeline itself
    ([check], [run], [ast]); in M0 it only exposes versions and renderer names.
*)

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
