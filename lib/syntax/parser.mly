/* Grammar of JusCore (language definition §4; architecture §5.3).

   The tokens are declared in tokens.mly, merged with this file (plan of M1,
   section 2.1). The grammar is written in layers, one nonterminal per level
   of precedence, without any precedence or associativity declaration (V-20),
   and must be free of conflicts (--strict).

   Departures from the EBNF of the definition 0.1-draft4, each with the
   decision that authorizes it:
   - an uppercase identifier without arguments is not a base for field
     access, and "UIDENT . LIDENT" always continues with "(" (definition
     §4.3, observations; Q-M1-08, DT-079; plan of M1, section 2.2): the
     nonterminal [postfix] separates [ctor_bare] from [atom];
   - the empty record literal "{}" is accepted (Q-M1-04, DT-079). */

%{
open Ast

let span (s, e) = Lexer.span_of_positions s e
let mk loc edesc = { edesc; espan = span loc }
let binop loc op left right = mk loc (Binop { op; left; right })
%}

%start <Ast.program> program
%start <Ast.expr> expr_only

%%

program:
  | CONTRACT contract = uident decls = list(decl) EOF
      { { contract; decls } }

/* An expression alone, for the scenario parser (DT-051). */
expr_only:
  | e = expr EOF { e }

/* Names */

uident:
  | name = UIDENT { { name; span = span $loc } }

lident:
  | name = LIDENT { { name; span = span $loc } }

/* Declarations (definition §4.1) */

decl:
  | STRUCTURE name = uident WHERE fields = list(field) END
      { Struct { name; fields; span = span $loc } }
  | INDUCTIVE name = uident WHERE ctors = nonempty_list(ctor_decl) END
      { Inductive { name; ctors; span = span $loc } }
  | DEF name = lident LPAREN params = separated_list(COMMA, param) RPAREN
    COLON ret = ty specs = list(spec) COLONEQ body = expr
      { Def { name; params; ret; specs; body; span = span $loc } }
  | ENTRY name = lident LPAREN params = separated_list(COMMA, param) RPAREN
    specs = list(spec) COLONEQ body = expr
      { Entry { name; params; specs; body; span = span $loc } }

field:
  | fname = lident COLON fty = ty { { fname; fty } }

ctor_decl:
  | BAR cname = uident
    cfields = loption(delimited(LPAREN, separated_nonempty_list(COMMA, field), RPAREN))
      { { cname; cfields } }

param:
  | pname = lident COLON pty = ty { { pname; pty } }

spec:
  | REQUIRES cond = expr { { kind = `Requires; cond; sspan = span $loc } }
  | ENSURES cond = expr { { kind = `Ensures; cond; sspan = span $loc } }

/* Types (definition §4.2) */

ty:
  | name = uident
    args = loption(delimited(LBRACKET, separated_nonempty_list(COMMA, ty), RBRACKET))
      { { tdesc = TName { name; args }; tspan = span $loc } }

/* Expressions (definition §4.3), from the lowest precedence to the highest */

expr:
  | LET name = lident ty = option(preceded(COLON, ty)) COLONEQ bound = expr
    IN body = expr
      { mk $loc (Let { name; ty; bound; body }) }
  | IF cond = expr THEN then_branch = expr ELSE else_branch = expr
      { mk $loc (If { cond; then_branch; else_branch }) }
  | h = match_header arms = nonempty_list(arm) END
      { let scrutinee, header = h in
        mk $loc (Match { scrutinee; arms; header }) }
  | e = or_expr { e }

/* From [match] to the end of [with]: the part underlined in the E401 of
   definition §11.4 (DT-076). */
match_header:
  | MATCH scrutinee = expr WITH { (scrutinee, span $loc) }

arm:
  | BAR pat = pattern FATARROW body = expr { { pat; body; aspan = span $loc } }

pattern:
  | UNDERSCORE { PWild (span $loc) }
  | name = uident
    subpats = loption(delimited(LPAREN, separated_nonempty_list(COMMA, subpat), RPAREN))
      { PCtor { name; subpats } }

subpat:
  | UNDERSCORE { SWild (span $loc) }
  | x = lident { SVar x }

or_expr:
  | l = or_expr OROR r = and_expr { binop $loc Or l r }
  | e = and_expr { e }

and_expr:
  | l = and_expr ANDAND r = cmp_expr { binop $loc And l r }
  | e = cmp_expr { e }

/* Not associative: at most one comparison (definition §4.3). */
cmp_expr:
  | l = add_expr op = cmp_op r = add_expr { binop $loc op l r }
  | e = add_expr { e }

%inline cmp_op:
  | EQEQ { Eq }
  | NEQ { Neq }
  | LT { Lt }
  | LE { Le }
  | GT { Gt }
  | GE { Ge }

add_expr:
  | l = add_expr op = add_op r = mul_expr { binop $loc op l r }
  | e = mul_expr { e }

%inline add_op:
  | PLUS { Add }
  | MINUS { Sub }

mul_expr:
  | l = mul_expr op = mul_op r = unary { binop $loc op l r }
  | e = unary { e }

%inline mul_op:
  | STAR { Mul }
  | SLASH { Div }
  | PERCENT { Mod }

unary:
  | BANG e = unary { mk $loc (Not e) }
  | e = postfix { e }

/* A constructor without arguments is not followed by "." (Q-M1-08). */
postfix:
  | e = atom { e }
  | e = ctor_bare { e }

ctor_bare:
  | name = uident { mk $loc (Ctor { name; args = [] }) }

atom:
  | record = atom DOT name = lident { mk $loc (Field { record; name }) }
  | e = primary { e }

primary:
  | l = literal { mk $loc (Lit l) }
  | x = lident { mk $loc (Var x) }
  | name = lident LPAREN args = separated_list(COMMA, expr) RPAREN
      { mk $loc (Call { name; args }) }
  | modname = uident DOT name = lident
    LPAREN args = separated_list(COMMA, expr) RPAREN
      { mk $loc (ModCall { modname; name; args }) }
  | name = uident LPAREN args = separated_nonempty_list(COMMA, expr) RPAREN
      { mk $loc (Ctor { name; args }) }
  | LBRACE fields = separated_list(COMMA, field_init) RBRACE
      { mk $loc (RecordLit fields) }
  | LBRACE record = expr WITH fields = separated_nonempty_list(COMMA, field_init)
    RBRACE
      { mk $loc (RecordUpdate { record; fields }) }
  | LBRACKET es = separated_list(COMMA, expr) RBRACKET { mk $loc (ListLit es) }
  /* No node for parentheses: the inner node takes their span. */
  | LPAREN e = expr RPAREN { { e with espan = span $loc } }
  | LPAREN value = expr COLON ty = ty RPAREN { mk $loc (Annot { value; ty }) }

field_init:
  | field = lident COLONEQ value = expr { { field; value } }

literal:
  | TRUE { LBool true }
  | FALSE { LBool false }
  | n = NAT { LNat n }
  | t = TEZ { LTez t }
  | s = STRING { LString s }
  | a = ADDRESS { LAddress a }
