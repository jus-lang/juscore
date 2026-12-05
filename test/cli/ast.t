Casos T-CLI-17 a 20, 31, 34 e 36 de specs/M1-testes.md, versão 1.10
(JC-M1-008): jus ast --json.

  $ printf 'contract C\n' > hdr.jus
  $ printf 'contract C\nentry e() := )\n' > bad.jus
  $ printf 'contract C\ndef f() : Nat := true\n' > types.jus

T-CLI-17: o JSON da AST no stdout, código 0, nada no stderr.
  $ jus ast hdr.jus --json
  {"file":"hdr.jus","contract":{"name":"C","span":{"start":{"line":1,"col":10},"end":{"line":1,"col":11}}},"decls":[]}
  $ jus ast hdr.jus --json >/dev/null

T-CLI-18: com erro de sintaxe, stdout vazio, o diagnóstico human no stderr e 1.
  $ jus ast bad.jus --json 2>/dev/null
  [1]
  $ jus ast bad.jus --json >/dev/null
  error[E101]: unexpected ')'; expected one of: expression
    --> bad.jus:2:14
  [1]

T-CLI-19: --json é obrigatório.
  $ jus ast hdr.jus >/dev/null 2>&1
  [3]

T-CLI-20: sem --typed, só o lexer e o parser rodam.
  $ jus ast types.jus --json >/dev/null

T-CLI-31: saída determinística.
  $ jus ast hdr.jus --json > a
  $ jus ast hdr.jus --json > b
  $ cmp a b

T-CLI-34: árvore profunda demais para a pilha: erro interno, código 3 (DT-095).
  $ awk 'BEGIN { printf "contract C\ndef f() : Bool :=\n"; for (i = 0; i < 100000; i++) printf "!"; print "true" }' > deep.jus
  $ OCAMLRUNPARAM=l=4k jus ast deep.jus --json 2>/dev/null
  [3]
  $ OCAMLRUNPARAM=l=4k jus ast deep.jus --json >/dev/null
  jus: internal error: the input is too deeply nested
  [3]

T-CLI-36: falha de gravação de uma saída maior que o buffer do canal (stdout
fechado): código 3 e stderr vazio, como no T-CLI-15 (DT-098, A1).
  $ awk 'BEGIN { print "contract C"; for (i = 0; i < 1000; i++) printf "def f%d() : Nat := 1\n", i }' > big.jus
  $ test "$(jus ast big.jus --json | wc -c)" -gt 65536
  $ jus ast big.jus --json 2>err >&-
  [3]
  $ cat err
