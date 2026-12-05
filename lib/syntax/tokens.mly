/* Tokens of JusCore (language definition §3; plan of M1, section 2.1).

   This file only declares the tokens. Menhir generates the module [Tokens]
   from it with --only-tokens, so that the lexer can be compiled before the
   parser. The parser (JC-M1-006) is generated from parser.mly merged with
   this file. */

/* Keywords (definition §3.4). */
%token CONTRACT STRUCTURE INDUCTIVE WHERE END DEF ENTRY REQUIRES ENSURES
%token LET IN IF THEN ELSE MATCH WITH TRUE FALSE

/* Identifiers (definition §3.3): the text as written. */
%token <string> LIDENT UIDENT

/* Literals (definition §3.5). NAT is the value; TEZ is the value in mutez;
   STRING is the value with the escapes resolved; ADDRESS is the text after
   the @. */
%token <Z.t> NAT TEZ
%token <string> STRING ADDRESS

/* Symbols (definition §3.6). The @ only starts an address literal. */
%token LPAREN RPAREN LBRACKET RBRACKET LBRACE RBRACE
%token COMMA COLON COLONEQ DOT BAR FATARROW UNDERSCORE
%token EQEQ NEQ LT LE GT GE
%token PLUS MINUS STAR SLASH PERCENT
%token ANDAND OROR BANG

%token EOF

%%
