Casos T-RUN-01 a 16 de specs/M1-testes.md, versão 1.13 (JC-M1-009): o
executor dos casos de conformidade. Cada cenário tem a sua raiz; os arquivos
são criados com printf, com os conteúdos da especificação.

T-RUN-01, 02, 05, 06, 08 e 10: casos que passam. bom.jus começa com o BOM;
crlf.jus é o e101.jus com \r\n; em meio.jus, o segundo -- expect: vem depois
de uma linha de outro tipo e é comentário. declare/ é fase inativa.
  $ mkdir -p a/lexical a/syntax a/declare
  $ printf '%s\n' '-- expect: ok' 'contract C' 'structure Storage where end' 'entry e() := { ops := [], storage := storage }' > a/syntax/ok.jus
  $ printf '%s\n' '-- expect: E101 3:14' 'contract C' 'entry e() := )' > a/syntax/e101.jus
  $ printf '%s\n' '-- expect: E101 4:14' '-- expect: E101 4:14' 'contract C' 'entry e() := )' > a/syntax/duplo.jus
  $ printf '\357\273\277%s\n' '-- expect: E101 3:14' > a/syntax/bom.jus
  $ printf '%s\n' 'contract C' 'entry e() := )' >> a/syntax/bom.jus
  $ printf '%s\r\n' '-- expect: E101 3:14' 'contract C' 'entry e() := )' > a/syntax/crlf.jus
  $ printf '%s\n' '-- expect: E101 4:14' 'contract C' '-- expect: ok' 'entry e() := )' > a/syntax/meio.jus
  $ printf '%s\n' '-- expect: E501 2:1' 'contract C' > a/declare/fora.jus
  $ runner --phases lexical,syntax a
  PASS syntax/bom.jus
  PASS syntax/crlf.jus
  PASS syntax/duplo.jus
  PASS syntax/e101.jus
  PASS syntax/meio.jus
  PASS syntax/ok.jus
  cases=6 passed=6 failed=0 malformed=0 errors=0

T-RUN-10: com declare ativa, fora.jus é executado e falha (o check do M1 não
emite E501); sem ela, acima, ele não aparece: foi pulado. Esta segunda
execução vale para o M1: quando o Declare existir (M2), o resultado de
fora.jus pode mudar, e o caso será revisto.
  $ runner --phases lexical,syntax,declare a
  FAIL declare/fora.jus
    expected: E501 2:1
    produced: ok
  PASS syntax/bom.jus
  PASS syntax/crlf.jus
  PASS syntax/duplo.jus
  PASS syntax/e101.jus
  PASS syntax/meio.jus
  PASS syntax/ok.jus
  cases=7 passed=6 failed=1 malformed=0 errors=0
  [1]

T-RUN-03, 04 e 09: casos que falham; saída 1. dois.jus mostra um conjunto
com mais de um par, ordenado por linha, coluna e código, como o coletor;
nove.jus, que uma posição de 9 dígitos é bem formada.
  $ mkdir -p b/syntax
  $ printf '%s\n' '-- expect: E101 3:15' 'contract C' 'entry e() := )' > b/syntax/coluna.jus
  $ printf '%s\n' '-- expect: ok' 'contract C' 'entry e() := )' > b/syntax/okerrado.jus
  $ printf '%s\n' '-- expect: E101 5:14' '-- expect: W602 1:1' '-- expect: E004 5:14' 'contract C' 'entry e() := )' > b/syntax/dois.jus
  $ printf '%s\n' '-- expect: E101 123456789:1' 'contract C' 'entry e() := )' > b/syntax/nove.jus
  $ runner --phases syntax b
  FAIL syntax/coluna.jus
    expected: E101 3:15
    produced: E101 3:14
  FAIL syntax/dois.jus
    expected: W602 1:1, E004 5:14, E101 5:14
    produced: E101 5:14
  FAIL syntax/nove.jus
    expected: E101 123456789:1
    produced: E101 3:14
  FAIL syntax/okerrado.jus
    expected: ok
    produced: E101 3:14
  cases=4 passed=0 failed=4 malformed=0 errors=0
  [1]

T-RUN-07: casos malformados (P2). Sem -- expect:; comentário antes do
cabeçalho; ok junto com um par; código curto; posição sem coluna; dois
espaços; espaço no fim; linha 0; zero à esquerda; mais de 9 dígitos.
  $ mkdir -p c/syntax
  $ printf '%s\n' 'contract C' > c/syntax/sem.jus
  $ printf '%s\n' '-- comentario' '-- expect: ok' 'contract C' > c/syntax/comentario.jus
  $ printf '%s\n' '-- expect: ok' '-- expect: E101 3:14' 'contract C' 'entry e() := )' > c/syntax/misto.jus
  $ printf '%s\n' '-- expect: E1 2:3' 'contract C' > c/syntax/codigo.jus
  $ printf '%s\n' '-- expect: E101 2' 'contract C' > c/syntax/posicao.jus
  $ printf '%s\n' '-- expect:  E101 3:14' 'contract C' > c/syntax/espacos.jus
  $ printf '%s\n' '-- expect: E101 3:14 ' 'contract C' > c/syntax/fim.jus
  $ printf '%s\n' '-- expect: E101 0:14' 'contract C' > c/syntax/zero.jus
  $ printf '%s\n' '-- expect: E101 03:14' 'contract C' > c/syntax/esquerda.jus
  $ printf '%s\n' '-- expect: ok' '-- expect: E101 1234567890:1' 'contract C' > c/syntax/longo.jus
  $ runner --phases syntax c
  MALFORMED syntax/codigo.jus: line 1: invalid expectation
  MALFORMED syntax/comentario.jus: no '-- expect:' line
  MALFORMED syntax/espacos.jus: line 1: invalid expectation
  MALFORMED syntax/esquerda.jus: line 1: invalid expectation
  MALFORMED syntax/fim.jus: line 1: invalid expectation
  MALFORMED syntax/longo.jus: line 2: invalid expectation
  MALFORMED syntax/misto.jus: 'ok' together with other expectations
  MALFORMED syntax/posicao.jus: line 1: invalid expectation
  MALFORMED syntax/sem.jus: no '-- expect:' line
  MALFORMED syntax/zero.jus: line 1: invalid expectation
  cases=10 passed=0 failed=0 malformed=10 errors=0
  [1]

T-RUN-11: contratos de referência; a expectativa é sempre o conjunto vazio.
  $ mkdir k
  $ printf '%s\n' 'contract C' 'structure Storage where end' 'entry e() := { ops := [], storage := storage }' > k/bom.jus
  $ printf '%s\n' 'contract C' 'entry e() := )' > k/ruim.jus
  $ runner --contracts k
  PASS bom.jus
  FAIL ruim.jus
    expected: ok
    produced: E101 2:14
  cases=2 passed=1 failed=1 malformed=0 errors=0
  [1]

T-RUN-12: fase ativa sem diretório; suíte vazia.
  $ mkdir -p d/syntax e/syntax
  $ cp a/syntax/e101.jus d/syntax/
  $ runner --phases lexical,syntax d
  ERROR lexical: missing phase directory
  PASS syntax/e101.jus
  cases=1 passed=1 failed=0 malformed=0 errors=1
  [1]
  $ runner --phases syntax e
  ERROR: no case was run
  cases=0 passed=0 failed=0 malformed=0 errors=1
  [1]

T-RUN-13: erros de organização (P4), nas fases e no modo de contratos; o
.scenario é ignorado.
  $ mkdir -p f/sintax f/syntax/sub
  $ touch f/README f/syntax/.gitkeep f/syntax/nota.txt
  $ cp a/syntax/e101.jus f/syntax/
  $ runner --phases syntax f
  ERROR README: not a phase directory
  ERROR sintax: not a phase directory
  ERROR syntax/.gitkeep: not a .jus file
  PASS syntax/e101.jus
  ERROR syntax/nota.txt: not a .jus file
  ERROR syntax/sub: subdirectory inside a phase
  cases=1 passed=1 failed=0 malformed=0 errors=5
  [1]
  $ mkdir -p g/sub
  $ cp k/bom.jus g/
  $ touch g/notas.txt g/bom.scenario
  $ runner --contracts g
  PASS bom.jus
  ERROR notas.txt: not a .jus file
  ERROR sub: subdirectory in the contracts directory
  cases=1 passed=1 failed=0 malformed=0 errors=2
  [1]

T-RUN-14: jus defeituoso, simulado por um script. O executor chama
<jus> check <arquivo> --diagnostics=json.
  $ cat > fakejus <<'EOF'
  > #!/bin/sh
  > case "$1" in version) exit 0 ;; esac
  > case "$2" in
  >   *tres.jus) echo 'jus: internal error: boom' >&2; exit 3 ;;
  >   *vazio1.jus) echo '[]'; exit 1 ;;
  >   *erro0.jus) echo '[{"code":"E101","span":{"start":{"line":3,"col":14}}}]'; exit 0 ;;
  >   *lixo.jus) echo 'not json'; exit 1 ;;
  >   *aviso.jus) echo '[{"code":"W602","span":{"start":{"line":2,"col":1}}}]'; exit 0 ;;
  >   *forma.jus) echo '[{"code":"E101"}]'; exit 1 ;;
  >   *controle.jus) printf 'jus: a\033[31mb\n' >&2; exit 3 ;;
  >   */semcodigo.jus) echo '[{"code":"","span":{"start":{"line":1,"col":1}}}]'; exit 1 ;;
  >   */xcodigo.jus) echo '[{"code":"X1","span":{"start":{"line":1,"col":1}}}]'; exit 1 ;;
  >   */rcodigo.jus) echo '[{"code":"R004","span":{"start":{"line":2,"col":1}}}]'; exit 0 ;;
  > esac
  > exit 9
  > EOF
  $ chmod +x fakejus
  $ mkdir -p h/syntax
  $ printf '%s\n' '-- expect: ok' 'contract C' > h/syntax/tres.jus
  $ printf '%s\n' '-- expect: ok' 'contract C' > h/syntax/vazio1.jus
  $ printf '%s\n' '-- expect: E101 3:14' 'contract C' > h/syntax/erro0.jus
  $ printf '%s\n' '-- expect: ok' 'contract C' > h/syntax/lixo.jus
  $ printf '%s\n' '-- expect: W602 2:1' 'contract C' > h/syntax/aviso.jus
  $ printf '%s\n' '-- expect: E101 3:14' 'contract C' > h/syntax/forma.jus
  $ printf '%s\n' '-- expect: ok' 'contract C' > h/syntax/controle.jus
  $ printf '%s\n' '-- expect: ok' 'contract C' > h/syntax/semcodigo.jus
  $ printf '%s\n' '-- expect: ok' 'contract C' > h/syntax/xcodigo.jus
  $ printf '%s\n' '-- expect: R004 2:1' 'contract C' > h/syntax/rcodigo.jus
  $ runner --jus ./fakejus --phases syntax h
  PASS syntax/aviso.jus
  FAIL syntax/controle.jus: jus exited with 3: jus: a\x1b[31mb
  FAIL syntax/erro0.jus: jus exited with 0 but reported errors
  FAIL syntax/forma.jus: invalid output from jus
  FAIL syntax/lixo.jus: invalid output from jus
  FAIL syntax/rcodigo.jus: jus exited with 0 but reported errors
  FAIL syntax/semcodigo.jus: invalid output from jus
  FAIL syntax/tres.jus: jus exited with 3: jus: internal error: boom
  FAIL syntax/vazio1.jus: jus exited with 1 but reported no errors
  FAIL syntax/xcodigo.jus: invalid output from jus
  cases=10 passed=1 failed=9 malformed=0 errors=0
  [1]

T-RUN-15: erros de uso e de infraestrutura; saída 2, stdout vazio.
  $ runner 2>/dev/null
  [2]
  $ runner
  runner: usage: runner [--jus <exe>] (--phases <list> <root> | --contracts <dir>)
  [2]
  $ runner --phases syntax
  runner: usage: runner [--jus <exe>] (--phases <list> <root> | --contracts <dir>)
  [2]
  $ runner --phases syntax a extra
  runner: usage: runner [--jus <exe>] (--phases <list> <root> | --contracts <dir>)
  [2]
  $ runner --phases syntax a --contracts k
  runner: usage: runner [--jus <exe>] (--phases <list> <root> | --contracts <dir>)
  [2]
  $ runner --phase syntax a
  runner: usage: runner [--jus <exe>] (--phases <list> <root> | --contracts <dir>)
  [2]
  $ runner --contracts nao-existe
  runner: 'nao-existe' is not a directory
  [2]
  $ runner --phases syntax,foo a
  runner: unknown phase 'foo'
  [2]
  $ runner --phases syntax,syntax a
  runner: phase 'syntax' given twice
  [2]
  $ runner --phases runtime a
  runner: phase 'runtime' is not supported before milestone M4
  [2]
  $ runner --phases syntax nao-existe
  runner: 'nao-existe' is not a directory
  [2]
  $ runner --jus ./nao-existe --phases syntax a
  runner: './nao-existe version' did not exit with 0
  [2]
  $ runner --jus ./nao-existe --phases syntax a 2>/dev/null
  [2]

T-RUN-16: relatório determinístico.
  $ runner --phases syntax b > r1
  [1]
  $ runner --phases syntax b > r2
  [1]
  $ cmp r1 r2
