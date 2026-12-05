(** JSON of the abstract syntax tree, for [jus ast --json] (architecture §5.4
    and §7; schema of DT-052, I7; names of DT-092).

    {b Two JSON conventions in the tool.} The JSON of diagnostics omits absent
    fields and empty lists (DOI-06). The JSON of the tree keeps them: an absent
    option is [null], and a list is always present, even when empty.

    {b General rules.} Every node is an object. A node of a sum type has
    ["kind"] as its first key. The other keys follow the order of the fields of
    {!Ast}, and ["span"] comes last. Arbitrary-precision integers ([Nat] and
    mutez) are decimal strings; lines and columns are integers. Strings are
    written in UTF-8 as they are. The output is compact and deterministic.

    {b Spans} are [{"start": {"line", "col"}, "end": {"line", "col"}}], without
    the file, which appears once, at the top of the program. Precondition: every
    span of the program is in the file of the [contract] header, as
    {!Parse.parse_program} produces them; it is not checked.

    {b Objects.} The key ["type"] never appears: it is reserved for the typed
    tree of milestone M3; the types written by the user are under ["ty"].
    - program: [{file, contract, decls}];
    - identifier: [{name, span}]; type: [{name, args, span}];
    - expressions, by ["kind"]: [lit] [{kind, value, span}], where [value] is
      the literal; [var] [{kind, name, span}]; [call]
      [{kind, name, args, span}]; [modcall] [{kind, module, name, args, span}];
      [ctor] [{kind, name, args, span}]; [field] [{kind, record, name, span}];
      [record] [{kind, fields, span}], each field [{name, value}]; [update]
      [{kind, record, fields, span}]; [list] [{kind, elements, span}]; [annot]
      [{kind, value, ty, span}]; [let] [{kind, name, ty, bound, body, span}],
      [ty] possibly [null]; [if] [{kind, cond, then, else, span}]; [match]
      [{kind, scrutinee, arms, header, span}]; [binop]
      [{kind, op, left, right, span}], [op] being the spelling of the operator
      (["+"], ["=="], ["&&"]); [not] [{kind, operand, span}];
    - literals, by ["kind"]: [bool] (a JSON boolean), [nat], [tez] (in mutez),
      [string], [address] (without the [@]), each [{kind, value}];
    - match arm: [{pattern, body, span}]; patterns: [wild] [{kind, span}],
      [ctor] [{kind, name, args}]; subpatterns: [wild] [{kind, span}], [var]
      [{kind, name}];
    - clause: [{kind, cond, span}], [kind] being ["requires"] or ["ensures"], in
      source order;
    - field and parameter: [{name, ty}]; declared constructor: [{name, fields}];
    - declarations, by ["kind"]: [structure] [{kind, name, fields, span}];
      [inductive] [{kind, name, ctors, span}]; [def]
      [{kind, name, params, ret, specs, body, span}]; [entry]
      [{kind, name, params, specs, body, span}]. *)

val program : Ast.program -> Yojson.Safe.t
(** [program p] is the JSON object of [p]. *)

val to_string : Ast.program -> string
(** [to_string p] is the compact text of [program p] followed by a newline: the
    output of [jus ast --json]. *)
