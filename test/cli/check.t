Casos T-CLI-21 a 30, 32, 33 e 35 de specs/M1-testes.md, versão 1.8
(JC-M1-008): jus check, e os erros de uso de jus check e jus ast.

  $ printf 'contract C\nstructure Storage where end\nentry e() := { ops := [], storage := storage }\n' > ok.jus
  $ printf 'contract C\nentry e() := )\n' > bad.jus
  $ printf 'contract C\nentry e() := 5tez\n' > lex.jus

T-CLI-21: sem diagnósticos, nada no human, [] no json, código 0.
  $ jus check ok.jus
  $ jus check ok.jus --diagnostics=json
  []

T-CLI-22: os diagnósticos no stdout, nada no stderr, código 1.
  $ jus check bad.jus 2>/dev/null
  error[E101]: unexpected ')'; expected one of: expression
    --> bad.jus:2:14
  [1]
  $ jus check bad.jus >/dev/null
  [1]

T-CLI-23: o renderizador human do M0.
  $ jus check lex.jus
  error[E004]: invalid numeric literal '5tez'
    --> lex.jus:2:14
  [1]

T-CLI-24: o renderizador json.
  $ jus check lex.jus --diagnostics=json
  [{"code":"E004","severity":"error","message":"invalid numeric literal '5tez'","span":{"file":"lex.jus","start":{"line":2,"col":14},"end":{"line":2,"col":18}}}]
  [1]

T-CLI-25: renderizador desconhecido.
  $ jus check ok.jus --diagnostics=nao-existe >/dev/null 2>&1
  [3]

T-CLI-35: o valor do renderizador não pode ser abreviado.
  $ jus check ok.jus --diagnostics=hum >/dev/null 2>&1
  [3]

T-CLI-26: arquivo inexistente.
  $ jus check nao.jus 2>/dev/null
  [3]
  $ jus ast nao.jus --json 2>/dev/null
  [3]

T-CLI-27: diretório.
  $ mkdir d.jus
  $ jus check d.jus >/dev/null 2>&1
  [3]

T-CLI-28: caminho que não é UTF-8, sem criar o arquivo.
  $ jus check "$(printf 'a\377.jus')" >/dev/null 2>&1
  [3]
  $ jus ast "$(printf 'a\377.jus')" --json >/dev/null 2>&1
  [3]

T-CLI-29: o caminho é impresso como recebido.
  $ mkdir sub && cp bad.jus sub/
  $ jus check ./sub/bad.jus 2>/dev/null
  error[E101]: unexpected ')'; expected one of: expression
    --> ./sub/bad.jus:2:14
  [1]

T-CLI-30: a extensão é só informativa.
  $ cp ok.jus ok.txt
  $ jus check ok.txt

T-CLI-32: sem arquivo, argumento a mais, opção e comando abreviados.
  $ jus check >/dev/null 2>&1
  [3]
  $ jus check ok.jus extra >/dev/null 2>&1
  [3]
  $ jus ast ok.jus --js >/dev/null 2>&1
  [3]
  $ jus chec ok.jus >/dev/null 2>&1
  [3]

T-CLI-33: a ajuda em texto simples sai com 0 (o texto não é congelado).
  $ jus check --help=plain >/dev/null
  $ jus ast --help=plain >/dev/null
