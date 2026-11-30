Casos T-CLI-03, 04, 08 e 13 de specs/M0-testes.md, versão 4.5 (JC-M0-011).

T-CLI-03: jus diagnostics --list, só o stdout, código 0.
  $ jus diagnostics --list 2>/dev/null
  human
  json

T-CLI-04: jus diagnostics --list, texto exato.
  $ jus diagnostics --list
  human
  json

T-CLI-08: jus diagnostics sem --list sai com 3.
  $ jus diagnostics >/dev/null 2>&1
  [3]

T-CLI-13: argumento a mais sai com 3.
  $ jus diagnostics --list extra >/dev/null 2>&1
  [3]
