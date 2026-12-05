type ident = { name : string; span : Loc.span }

type ty = { tdesc : ty_desc; tspan : Loc.span }
and ty_desc = TName of { name : ident; args : ty list }

type literal =
  | LBool of bool
  | LNat of Z.t
  | LTez of Z.t
  | LString of string
  | LAddress of string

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
  | ModCall of { modname : ident; name : ident; args : expr list }
  | Ctor of { name : ident; args : expr list }
  | Field of { record : expr; name : ident }
  | RecordLit of field_init list
  | RecordUpdate of { record : expr; fields : field_init list }
  | ListLit of expr list
  | Annot of { value : expr; ty : ty }
  | Let of { name : ident; ty : ty option; bound : expr; body : expr }
  | If of { cond : expr; then_branch : expr; else_branch : expr }
  | Match of { scrutinee : expr; arms : arm list; header : Loc.span }
  | Binop of { op : binop; left : expr; right : expr }
  | Not of expr

and field_init = { field : ident; value : expr }
and arm = { pat : pattern; body : expr; aspan : Loc.span }

and pattern =
  | PWild of Loc.span
  | PCtor of { name : ident; subpats : subpat list }

and subpat = SWild of Loc.span | SVar of ident

type spec = { kind : [ `Requires | `Ensures ]; cond : expr; sspan : Loc.span }
type field = { fname : ident; fty : ty }
type param = { pname : ident; pty : ty }
type ctor = { cname : ident; cfields : field list }

type decl =
  | Struct of { name : ident; fields : field list; span : Loc.span }
  | Inductive of { name : ident; ctors : ctor list; span : Loc.span }
  | Def of {
      name : ident;
      params : param list;
      ret : ty;
      specs : spec list;
      body : expr;
      span : Loc.span;
    }
  | Entry of {
      name : ident;
      params : param list;
      specs : spec list;
      body : expr;
      span : Loc.span;
    }

type program = { contract : ident; decls : decl list }
