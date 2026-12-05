(* JSON of the abstract syntax tree. The schema is in ast_json.mli. *)

open Ast

type t = Yojson.Safe.t

let pos (p : Loc.pos) : t =
  `Assoc [ ("line", `Int p.line); ("col", `Int p.col) ]

(* A span without the file (DT-052): the file is at the top of the program. *)
let span (s : Loc.span) : t =
  `Assoc [ ("start", pos s.start); ("end", pos s.stop) ]

let list f l : t = `List (List.map f l)

let ident (x : ident) : t =
  `Assoc [ ("name", `String x.name); ("span", span x.span) ]

let rec ty (t : ty) : t =
  match t.tdesc with
  | TName { name; args } ->
      `Assoc
        [ ("name", ident name); ("args", list ty args); ("span", span t.tspan) ]

let literal : literal -> t = function
  | LBool b -> `Assoc [ ("kind", `String "bool"); ("value", `Bool b) ]
  | LNat z ->
      `Assoc [ ("kind", `String "nat"); ("value", `String (Z.to_string z)) ]
  | LTez z ->
      `Assoc [ ("kind", `String "tez"); ("value", `String (Z.to_string z)) ]
  | LString s -> `Assoc [ ("kind", `String "string"); ("value", `String s) ]
  | LAddress a -> `Assoc [ ("kind", `String "address"); ("value", `String a) ]

let binop_spelling = function
  | Add -> "+"
  | Sub -> "-"
  | Mul -> "*"
  | Div -> "/"
  | Mod -> "%"
  | Eq -> "=="
  | Neq -> "!="
  | Lt -> "<"
  | Le -> "<="
  | Gt -> ">"
  | Ge -> ">="
  | And -> "&&"
  | Or -> "||"

(* A node of a sum type: [kind] first, then the fields, then [span]. *)
let node kind fields sp : t =
  `Assoc ((("kind", `String kind) :: fields) @ [ ("span", span sp) ])

let rec expr (e : expr) : t =
  let n kind fields = node kind fields e.espan in
  match e.edesc with
  | Lit l -> n "lit" [ ("value", literal l) ]
  | Var x -> n "var" [ ("name", ident x) ]
  | Call { name; args } ->
      n "call" [ ("name", ident name); ("args", list expr args) ]
  | ModCall { modname; name; args } ->
      n "modcall"
        [
          ("module", ident modname);
          ("name", ident name);
          ("args", list expr args);
        ]
  | Ctor { name; args } ->
      n "ctor" [ ("name", ident name); ("args", list expr args) ]
  | Field { record; name } ->
      n "field" [ ("record", expr record); ("name", ident name) ]
  | RecordLit fields -> n "record" [ ("fields", list field_init fields) ]
  | RecordUpdate { record; fields } ->
      n "update" [ ("record", expr record); ("fields", list field_init fields) ]
  | ListLit es -> n "list" [ ("elements", list expr es) ]
  | Annot { value; ty = t } -> n "annot" [ ("value", expr value); ("ty", ty t) ]
  | Let { name; ty = t; bound; body } ->
      n "let"
        [
          ("name", ident name);
          ("ty", match t with None -> `Null | Some t -> ty t);
          ("bound", expr bound);
          ("body", expr body);
        ]
  | If { cond; then_branch; else_branch } ->
      n "if"
        [
          ("cond", expr cond);
          ("then", expr then_branch);
          ("else", expr else_branch);
        ]
  | Match { scrutinee; arms; header } ->
      n "match"
        [
          ("scrutinee", expr scrutinee);
          ("arms", list arm arms);
          ("header", span header);
        ]
  | Binop { op; left; right } ->
      n "binop"
        [
          ("op", `String (binop_spelling op));
          ("left", expr left);
          ("right", expr right);
        ]
  | Not e -> n "not" [ ("operand", expr e) ]

and field_init (f : field_init) : t =
  `Assoc [ ("name", ident f.field); ("value", expr f.value) ]

and arm (a : arm) : t =
  `Assoc
    [
      ("pattern", pattern a.pat); ("body", expr a.body); ("span", span a.aspan);
    ]

and pattern : pattern -> t = function
  | PWild sp -> `Assoc [ ("kind", `String "wild"); ("span", span sp) ]
  | PCtor { name; subpats } ->
      `Assoc
        [
          ("kind", `String "ctor");
          ("name", ident name);
          ("args", list subpat subpats);
        ]

and subpat : subpat -> t = function
  | SWild sp -> `Assoc [ ("kind", `String "wild"); ("span", span sp) ]
  | SVar x -> `Assoc [ ("kind", `String "var"); ("name", ident x) ]

let spec (s : spec) : t =
  let kind =
    match s.kind with `Requires -> "requires" | `Ensures -> "ensures"
  in
  node kind [ ("cond", expr s.cond) ] s.sspan

let field (f : field) : t = `Assoc [ ("name", ident f.fname); ("ty", ty f.fty) ]
let param (p : param) : t = `Assoc [ ("name", ident p.pname); ("ty", ty p.pty) ]

let ctor (c : ctor) : t =
  `Assoc [ ("name", ident c.cname); ("fields", list field c.cfields) ]

let decl : decl -> t = function
  | Struct { name; fields; span = sp } ->
      node "structure"
        [ ("name", ident name); ("fields", list field fields) ]
        sp
  | Inductive { name; ctors; span = sp } ->
      node "inductive" [ ("name", ident name); ("ctors", list ctor ctors) ] sp
  | Def { name; params; ret; specs; body; span = sp } ->
      node "def"
        [
          ("name", ident name);
          ("params", list param params);
          ("ret", ty ret);
          ("specs", list spec specs);
          ("body", expr body);
        ]
        sp
  | Entry { name; params; specs; body; span = sp } ->
      node "entry"
        [
          ("name", ident name);
          ("params", list param params);
          ("specs", list spec specs);
          ("body", expr body);
        ]
        sp

let program (p : program) : t =
  `Assoc
    [
      ("file", `String p.contract.span.file);
      ("contract", ident p.contract);
      ("decls", list decl p.decls);
    ]

let to_string p = Yojson.Safe.to_string (program p) ^ "\n"
