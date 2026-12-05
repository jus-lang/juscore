(** Abstract syntax tree of a JusCore contract (architecture §5.4).

    The tree mirrors the grammar of the language definition §4 and carries no
    type information. Every node, every type written by the user and every
    specification clause carries a {!Loc.span} (architecture §5.1).

    Differences from the sketch in architecture §5.4, approved by the project
    lead (DT-080), pending the architecture 0.1-draft7:
    - constructors with more than one argument use inline records, so that every
      component has a name (for the code that walks the tree and for the JSON of
      [jus ast --json], DT-052);
    - field initializations ([f := e]) are a record, {!field_init}, instead of a
      pair;
    - {!Match} also keeps the span of its header (DT-076).

    The parser does not resolve names: a {!Call} may refer to a [def] or to a
    built-in function, and a {!Ctor} to a user constructor or to [Some] or
    [None]. That is the job of name resolution (milestone M2). *)

type ident = { name : string; span : Loc.span }
(** A name as written in the source, with its span. *)

type ty = { tdesc : ty_desc; tspan : Loc.span }
(** A type written by the user ([Nat], [List[Address]], ...). *)

and ty_desc =
  | TName of { name : ident; args : ty list }
      (** [args] is empty for a type without brackets, such as [Nat]. *)

type literal =
  | LBool of bool
  | LNat of Z.t  (** Arbitrary precision (definition §3.5). *)
  | LTez of Z.t  (** In mutez, between 0 and 2{^ 63} - 1 (definition §3.5). *)
  | LString of string  (** The value, with the escapes already resolved. *)
  | LAddress of string  (** The characters after [@]. *)

type binop =
  | Add
  | Sub
  | Mul
  | Div
  | Mod
  | Eq
  | Neq
  | Lt
  | Le
  | Gt
  | Ge
  | And
  | Or

type expr = { edesc : expr_desc; espan : Loc.span }

and expr_desc =
  | Lit of literal
  | Var of ident
  | Call of { name : ident; args : expr list }
      (** [f(a, b)]: a [def] or a global built-in, such as [transfer] or [fail].
      *)
  | ModCall of { modname : ident; name : ident; args : expr list }
      (** [List.length(xs)]: a built-in of a module. *)
  | Ctor of { name : ident; args : expr list }
      (** [Claimed], [Some(x)]. [args] is empty without parentheses. Empty
          parentheses ([Claimed()]) are a syntax error, E101 (DT-079). *)
  | Field of { record : expr; name : ident }  (** [e.f]. *)
  | RecordLit of field_init list
      (** [{ f := e, ... }]. The empty literal [{}] is accepted by the grammar
          and is [RecordLit []] (DT-079). *)
  | RecordUpdate of { record : expr; fields : field_init list }
      (** [{ e with f := e, ... }]. *)
  | ListLit of expr list  (** [[e, ...]]. *)
  | Annot of { value : expr; ty : ty }  (** [(e : T)]. *)
  | Let of { name : ident; ty : ty option; bound : expr; body : expr }
      (** [let x [: T] := bound in body]. *)
  | If of { cond : expr; then_branch : expr; else_branch : expr }
  | Match of { scrutinee : expr; arms : arm list; header : Loc.span }
      (** [match e with arms end]. [header] spans from [match] to the end of
          [with]: the part that definition §11.4 underlines for E401 (DT-076).
          The span of the whole node goes up to the end of [end]. *)
  | Binop of { op : binop; left : expr; right : expr }
  | Not of expr  (** [!e]. *)

and field_init = { field : ident; value : expr }
(** [f := e], in a record literal or update. *)

and arm = { pat : pattern; body : expr; aspan : Loc.span }
(** [| pattern => body]. *)

and pattern =
  | PWild of Loc.span  (** [_]. *)
  | PCtor of { name : ident; subpats : subpat list }
      (** [| A =>], [| B(x, _) =>]. [subpats] is empty without parentheses.
          Empty parentheses are a syntax error, E101 (DT-079). *)

and subpat = SWild of Loc.span | SVar of ident

type spec = { kind : [ `Requires | `Ensures ]; cond : expr; sspan : Loc.span }
(** A [requires] or [ensures] clause (definition §7). *)

type field = { fname : ident; fty : ty }
(** A field of a [structure] or of a constructor. *)

type param = { pname : ident; pty : ty }
type ctor = { cname : ident; cfields : field list }

type decl =
  | Struct of { name : ident; fields : field list; span : Loc.span }
  | Inductive of { name : ident; ctors : ctor list; span : Loc.span }
  | Def of {
      name : ident;
      params : param list;
      ret : ty;
      specs : spec list;  (** In source order (definition §7.4). *)
      body : expr;
      span : Loc.span;
    }
  | Entry of {
      name : ident;
      params : param list;
      specs : spec list;  (** In source order (definition §7.4). *)
      body : expr;
      span : Loc.span;
    }

type program = { contract : ident; decls : decl list }
(** A whole file: the [contract] header and the declarations in source order. A
    missing or repeated header has no representation: the parser reports it as
    E103. *)
