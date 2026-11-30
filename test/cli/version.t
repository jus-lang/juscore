Casos T-CLI-01, 02, 09 e 12 de specs/M0-testes.md, versão 4.5 (JC-M0-011).
O cram mistura stdout e stderr; os redirecionamentos isolam cada fluxo.

T-CLI-01: jus version, só o stdout, código 0.
  $ jus version 2>/dev/null
  jus 0.1.0-dev
  language definition 0.1-draft4
  implementation architecture 0.1-draft6

T-CLI-02: jus version, texto exato e nada no stderr.
  $ jus version
  jus 0.1.0-dev
  language definition 0.1-draft4
  implementation architecture 0.1-draft6

T-CLI-09: argumento e opção a mais saem com 3.
  $ jus version extra >/dev/null 2>&1
  [3]
  $ jus version --opcao-inexistente >/dev/null 2>&1
  [3]

T-CLI-12: não há --version; a versão sai só por jus version.
  $ jus --version >/dev/null 2>&1
  [3]
