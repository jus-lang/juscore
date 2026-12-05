Casos T-CLI-05, 06, 07, 10, 11, 14, 15 e 16 de specs/M0-testes.md, versão 4.6
(JC-M0-011); T-CLI-05, 06 e 16 revistos pela especificação do M1, versão 1.8
(JC-M1-008).

T-CLI-05: comando inexistente; stdout vazio e mensagem curta no stderr, código 3.
Revisto no M1: a mensagem do Cmdliner cita os quatro comandos (texto D,
congelado na revisão da JC-M1-008).
  $ jus nao-existe 2>/dev/null
  [3]
  $ jus nao-existe >/dev/null
  Usage: jus [--help] COMMAND …
  jus: unknown command 'nao-existe'. Must be one of 'ast', 'check',
       'diagnostics' or 'version'
  [3]

T-CLI-06: run ainda não existe (revisto no M1; check e ast passaram aos T-CLI-17
a 35, em ast.t e check.t; atualizado de novo no M4).
  $ jus run x.scenario >/dev/null 2>&1
  [3]

T-CLI-07: jus sem argumentos sai com 3.
  $ jus >/dev/null 2>&1
  [3]

T-CLI-10: verificação de revisão sobre todos os arquivos .t deste diretório:
nenhum contém o marcador de caminho absoluto do cram, caminhos do Nix ou do
clone, datas ou horas (lista exata em specs/M0-testes.md, seção F).

T-CLI-11: ajuda em texto simples sai com 0 (o texto não é congelado).
  $ jus --help=plain >/dev/null
  $ jus version --help=plain >/dev/null

T-CLI-14: abreviações de comandos e opções são rejeitadas.
  $ jus vers >/dev/null 2>&1
  [3]
  $ jus diagnostics --li >/dev/null 2>&1
  [3]

T-CLI-15: falha de gravação no stdout (stdout fechado) sai com 3.
  $ jus version >&- 2>/dev/null
  [3]
  $ jus diagnostics --list >&- 2>/dev/null
  [3]

T-CLI-16: a seção EXIT STATUS da ajuda documenta os códigos de cada comando:
0 e 3 em version e diagnostics; 0, 1 e 3 em jus, check e ast (revisto no M1).
  $ for c in "" version diagnostics check ast; do
  >   jus $c --help=plain |
  >     awk '/^EXIT STATUS/ {s = 1; next} /^[^ ]/ {s = 0} s && $1 ~ /^[0-9]+$/ {print $1}'
  > done
  0
  1
  3
  0
  3
  0
  3
  0
  1
  3
  0
  1
  3
