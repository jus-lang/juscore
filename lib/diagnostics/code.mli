(** Diagnostic codes: the single source of the catalog of the language
    definition §10.3 (compile-time errors and warnings) and §10.4 (run-time
    failures). Codes are stable and are never reused for another meaning
    (definition §10.1). Every diagnostic uses one of these codes (AGENTS.md,
    rule 6). *)

type t =
  | E001  (** invalid character *)
  | E002  (** unterminated string literal *)
  | E003  (** unterminated block comment *)
  | E004  (** invalid numeric literal or tez overflow *)
  | E005  (** invalid escape sequence *)
  | E101  (** unexpected token *)
  | E102  (** block without [end] *)
  | E103  (** missing or repeated [contract] header *)
  | E201  (** unknown name *)
  | E202  (** unknown type *)
  | E203  (** unknown constructor *)
  | E204  (** unknown field *)
  | E205  (** duplicate definition or clash with a built-in name *)
  | E206  (** repeated field or parameter *)
  | E207  (** reserved name used as a variable *)
  | E208  (** [result] outside [ensures] *)
  | E209  (** [storage]/[ctx] outside an entry *)
  | E210  (** entry called as a function *)
  | E211  (** shadowing *)
  | E301  (** type mismatch *)
  | E302  (** operator not defined for the types *)
  | E303  (** wrong number of arguments *)
  | E304  (** type without equality where equality is required *)
  | E305  (** type cannot be inferred *)
  | E306  (** missing field in record literal *)
  | E307  (** extra field in record literal *)
  | E309  (** call cycle *)
  | E311  (** recursive type *)
  | E401  (** non-exhaustive match *)
  | W402  (** unreachable match arm *)
  | E403  (** constructor of another type *)
  | E404  (** match on a non-inductive type *)
  | E405  (** wrong number of subpatterns *)
  | E501  (** missing [structure Storage] *)
  | E502  (** no entry *)
  | E504  (** type not allowed in this place *)
  | E601  (** [Ops.*] outside [requires]/[ensures] *)
  | W602  (** trivially true clause *)
  | W603  (** trivially false clause *)
  | R001  (** [requires] is false *)
  | R002  (** [ensures] is false *)
  | R003  (** [fail(s)] *)
  | R004  (** negative subtraction *)
  | R005  (** division or remainder by zero *)
  | R006  (** insufficient balance for a transfer *)
  | R007  (** tez overflow *)

val to_string : t -> string
(** The code as written in the catalog, e.g. ["E301"]. Injective. *)

val severity : t -> [ `Error | `Warning ]
(** [`Warning] for the W codes; [`Error] for the E codes and for the R codes
    (run-time failures). *)

val all : t list
(** Every code, each exactly once, in catalog order. Used by the completeness
    test against the language definition. *)
