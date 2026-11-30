# Especificação dos testes do M0 — JusCore v0.1

Cópia da especificação local de testes do M0, versão 4.8 (28/11/2026), publicada como evidência de desenvolvimento (arquitetura §11.3). Cada caso `T-…` corresponde a um teste com o mesmo identificador em `test/unit/` ou `test/cli/`. As versões anteriores (1 a 4.7) ficam no histórico local da equipe (`specs/historico/`), não publicado; as mudanças entre versões estão resumidas na seção "Histórico", no fim. As referências `DT-0xx` apontam para `decisoes-M0.md`.

---

# Especificação dos testes do M0 (JC-M0-003)

Estado: **APROVADA** (versão 4, DT-035; arquitetura §11.2). Versão 4.8, 28/11/2026 (DT-053): ressalva na V-13 sobre a repetição dos cram. Versão 4.7 (DT-048): nova verificação V-19 (falha de gravação com o buffer mantido, por `/dev/full`) e a JC-M0-012 em H.3 com todas as verificações (V-01 a V-19). Versão 4.6 (DT-047): novos T-CLI-15 (falha de gravação no stdout sai com 3) e T-CLI-16 (a ajuda documenta só os códigos 0 e 3). Versão 4.5 (DT-045): novo T-CLI-14 (abreviações rejeitadas) e nova verificação V-18 (`renderer_names` derivado de `Render.all`). Versão 4.4 (DT-044): novo T-REN-08 (lacuna R7) e nota sobre o T-HUM-02. Versão 4.3 (DT-042): novo T-JSON-20 (lacuna J12) e T-JSON-02 com o objeto esperado extraído da definição (K2). Versão 4.2 (DT-040): novo T-COL-11 (lacuna encontrada pelo teste de mutação), spans do T-COL-03, 04 e 08 explicitados, e tabela H.3 dividida entre a JC-M0-009a e a JC-M0-009b. A versão 4.1 (DT-036) acrescentou a V-17 e esclareceu a V-13. Incorpora a revisão técnica aprovada na DT-033 e as decisões da DT-034. As versões 1 a 3 estão em `specs/historico/`; as mudanças estão no histórico, no fim. Nenhum arquivo de teste foi criado.

Fontes: definição `0.1-draft4`; arquitetura `0.1-draft6`, com a prevalência transitória das decisões listadas na DT-021 (draft7 não publicada); protocolo `1.0-draft2` (DT-010); decisões DT-001 a DT-034.

## 0. Convenções

**Status:** todos os casos desta versão são **F**, isto é, o resultado esperado decorre só das fontes oficiais ou de decisões humanas registradas. Os rótulos D (depende de decisão ordinária) e B (bloqueado) das versões anteriores não têm mais nenhuma ocorrência.

**Tipos:**
- **U:** teste de unidade Alcotest em `test/unit/`.
- **C:** teste cram em `test/cli/`.
- **V:** verificação de revisão (comando e inspeção humana, fora do `dune test`).

**Quando cada teste entra (DT-033, alternativa (a) da C2).** Os testes de cada módulo são transcritos desta especificação **na tarefa que implementa o módulo**, antes do código:
1. transcrever os casos da tarefa, literalmente;
2. registrar o estado vermelho (os testes não compilam, porque o módulo ainda não existe; não se criam stubs, DT-032);
3. implementar até o verde;
4. submeter testes e código à revisão humana.

A tabela H.3 diz qual tarefa transcreve cada caso. Assim, `dune build` e `dune test` voltam a passar ao fim de cada tarefa.

**Escopo:**
- Os testes do M0 não usam `test/conformance/` nem `test/contracts/`, diretórios protegidos que pertencem ao M1 em diante.
- Não se testa comportamento de fases futuras: lexer, parser, `Ast` (M1), `Types`/`Env` (M2), type checker, interpretador, `human` completo, `Code.explanation` e variantes D0–D3j (M5).

**Construção de valores:** os testes constroem `Loc.span` e `Diagnostic.t` diretamente, porque no M0 nenhuma fase produz diagnósticos. Não existe `Loc.none` (DT-015): todo span de teste é explícito.

**Notação:**
- `s(f, l1:c1, l2:c2)` = `{ file = f; start = {line=l1; col=c1}; stop = {line=l2; col=c2} }`.
- `d(code, span)` = diagnóstico com esse código e span, mensagem `"m"`, sem `expected`/`found` e com listas vazias.

**Arquivos e `dune` dos testes:**
- `test/unit/dune`: um único estanque `(tests (names …))`, um executável Alcotest por arquivo:
  - `test_loc` (JC-M0-006), `test_code` (JC-M0-007), `test_collector` (JC-M0-008), `test_render_json` (JC-M0-009a), `test_render_human` e `test_render` (JC-M0-009b), `test_pipeline` (JC-M0-011);
  - cada tarefa acrescenta o seu nome à lista. Um nome na lista sem o arquivo correspondente não compila.
- Com `implicit_transitive_deps false` (DT-019), o `libraries` declara diretamente tudo o que os testes nomeiam: `alcotest`, `loc`, `diagnostics` e `yojson`, mais `driver` a partir da JC-M0-011 (DOI-14).
- O oráculo do catálogo declara `(deps %{project_root}/docs/juscore-language-definition.md)`. Em tempo de execução, o teste roda em `_build/default/test/unit` e abre `../../docs/juscore-language-definition.md`.
- `test/cli/dune` (JC-M0-011): `(cram (deps %{bin:jus}))`. Arquivos: `version.t`, `diagnostics_list.t`, `usage.t`.

**Comportamento do cram** (verificado em 28/11/2026 com o dune 3.21.1):
- stdout e stderr do comando saem misturados, num único fluxo;
- o código de saída diferente de zero aparece numa linha `[n]`;
- o diretório absoluto do teste aparece substituído por `$TESTCASE_ROOT`.

Por isso, os casos de CLI separam os fluxos por redirecionamento no próprio comando.

---

## A. Catálogo — `Code` (U, `test_code.ml`; JC-M0-007)

### Oráculo independente (DOI-12)

O teste lê a definição da linguagem e considera as linhas entre o título `### 10.3` e o título `### 10.5`. Delas extrai os códigos das linhas de tabela que começam por `| ` seguido de uma letra `E`, `W` ou `R` e três dígitos. A extração usa só a biblioteca-padrão (`In_channel`, `String`, `List`), sem `str`. O oráculo não usa nada da implementação.

Conjunto esperado, verificado em 27/11/2026 com `awk`/`grep` sobre o HEAD `46388857…` (46 códigos: 36 E, 3 W, 7 R; a cópia pública da definição era idêntica em 28/11/2026):

```text
E001 E002 E003 E004 E005 E101 E102 E103
E201 E202 E203 E204 E205 E206 E207 E208 E209 E210 E211
E301 E302 E303 E304 E305 E306 E307 E309 E311
E401 W402 E403 E404 E405
E501 E502 E504
E601 W602 W603
R001 R002 R003 R004 R005 R006 R007
```

E308, E310 e E503 não existem (lacunas da numeração; códigos nunca são reutilizados, §10.1).

| ID | Caso | Esperado | Fonte |
|---|---|---|---|
| T-CODE-01 | Completude: conjunto de `List.map Code.to_string Code.all` contra o conjunto extraído pelo oráculo | Conjuntos iguais; a falha lista os códigos faltantes e os sobrando | Arq. §5.5, §9.4, §11.1; Def. §10.3, §10.4; DT-020; DOI-12 |
| T-CODE-02 | Sanidade do oráculo: cardinalidade do conjunto extraído | 46. Constante escrita pelo humano; se a definição mudar, o humano a atualiza | Proteção contra regressão do extrator |
| T-CODE-03 | Sem duplicatas em `Code.all` | `List.length Code.all` = cardinalidade do conjunto de `to_string` | Arq. §5.5 ("todos… e só eles") |
| T-CODE-04 | Formato de `to_string` | Todo elemento tem 4 caracteres: `E`, `W` ou `R` seguido de três dígitos | Def. §10.3, §10.4 |
| T-CODE-05 | Severidade dos E | `Code.severity c = `Error` para todo código de prefixo E | Def. §10.3 (erros) |
| T-CODE-06 | Severidade dos W | `` `Warning `` para todo código de prefixo W, e os W são exatamente W402, W602, W603 | Def. §6.5, §6.7, §10.3 |
| T-CODE-07 | Severidade dos R | `` `Error `` para R001–R007 | DOI-05 (DT-023) |
| T-CODE-08 | `explanation` | Fora do M0: `Code.explanation` entra no M5, com a D3 e a D3j (DT-029). Verificações previstas para o M5: texto de E301 igual ao da §3.1 do protocolo; texto não vazio para os 46 códigos | DT-029 |
| T-CODE-09 | Completude do **tipo** em relação a `all` | O teste contém (i) uma função `match` sobre `Code.t` que lista os 46 construtores **sem curinga** e (ii) a lista literal desses 46 construtores; cada elemento da lista pertence a `Code.all`, e a lista tem 46 elementos. Um construtor novo no tipo impede a compilação do teste, porque o aviso 8 (`match` não exaustivo) é erro no perfil `dev` do dune, e obriga a revisão | Arq. §5.5 ("só eles"); DT-033 (C4) |

---

## B. Localizações — `Loc` (U, `test_loc.ml`; JC-M0-006)

Biblioteca `lib/loc/`, sem dependências; exporta só `pos`, `span` e `merge` (DT-015). Comportamento de `merge` pela DOI-03 (DT-023). A interface é conferida em V-11.

| ID | Caso | Esperado | Fonte |
|---|---|---|---|
| T-LOC-01 | `merge s(a,1:1,1:5) s(a,1:8,1:10)` | `s(a,1:1,1:10)` | Arq. §5.1; DOI-03 |
| T-LOC-02 | Comutatividade: `merge y x` = `merge x y` para o par de T-LOC-01 | Igual | DOI-03 |
| T-LOC-03 | Contenção: `merge s(a,2:1,5:3) s(a,3:4,3:9)` | `s(a,2:1,5:3)` | DOI-03 |
| T-LOC-04 | Ordem lexicográfica (linha antes da coluna): `merge s(a,1:10,1:12) s(a,2:1,2:3)` | `s(a,1:10,2:3)` | DOI-03 |
| T-LOC-05 | Arquivos diferentes: `merge s(a,1:1,1:2) s(b,1:1,1:2)` | Exceção exatamente igual a `Invalid_argument "Loc.merge"` (o `check_raises` do Alcotest compara também a mensagem) | DOI-03 |
| T-LOC-06 | Idempotência: `merge x x` | `x` | DOI-03 |
| T-LOC-07 | Associatividade: x = `s(a,1:1,1:5)`, y = `s(a,2:1,2:4)`, z = `s(a,1:3,3:2)` | `merge (merge x y) z` = `merge x (merge y z)` = `s(a,1:1,3:2)` | DOI-03 (envoltório) |
| T-LOC-08 | Largura zero: `merge s(a,3:5,3:5) s(a,3:1,3:9)` e `merge s(a,3:5,3:5) s(a,3:7,3:7)` | `s(a,3:1,3:9)` e `s(a,3:5,3:7)` | DOI-03; spans vazios aparecem em erros de fim de arquivo (M1) |
| T-LOC-09 | Sem normalização de caminhos: `merge s("a.jus",1:1,1:2) s("./a.jus",1:1,1:2)` | `Invalid_argument "Loc.merge"` | DT-028 (caminhos como recebidos); DOI-03 |

---

## C. Coletor — `Collector` (U, `test_collector.ml`; JC-M0-008)

Ordenação pela DOI-04 (DT-023): arquivo (`String.compare`, por bytes), linha inicial, coluna inicial e código (`String.compare` sobre `Code.to_string`); ordenação estável; sem deduplicação.

| ID | Caso | Esperado | Fonte |
|---|---|---|---|
| T-COL-01 | `to_list (create ())` | `[]` | Arq. §5.5 |
| T-COL-02 | Reportar `d(E201,s(b.jus,1:1,1:2))`, `d(E301,s(a.jus,3:5,3:6))`, `d(E302,s(a.jus,3:2,3:3))`, `d(W602,s(a.jus,1:9,1:13))`, nesta ordem | W602 (a 1:9), E302 (a 3:2), E301 (a 3:5), E201 (b 1:1) | Arq. §5.5 |
| T-COL-03 | Mesma posição, códigos diferentes: `d(W402,s(a.jus,5:3,5:4))` e depois `d(E401,s(a.jus,5:3,5:4))` | E401, W402 | Arq. §5.5; DOI-04 |
| T-COL-04 | Empate total na chave: dois `d(E301,s(a.jus,2:2,2:3))`, com mensagens `"x"` e `"y"`, nesta ordem | `"x"` antes de `"y"` (estável) | DOI-04 |
| T-COL-05 | Duplicata exata reportada duas vezes | Os dois aparecem | DOI-04 |
| T-COL-06 | Dois coletores independentes: reportar em `c1` não afeta `to_list c2` | `to_list c2 = []` | Arq. §3 |
| T-COL-07 | `to_list` chamado duas vezes seguidas | Resultados iguais | Arq. §7; DT-020 |
| T-COL-08 | Ordem numérica: reportar `d(E301,s(a.jus,10:1,10:2))`, `d(E301,s(a.jus,9:1,9:2))`, `d(E301,s(a.jus,9:10,9:11))` e `d(E301,s(a.jus,9:9,9:10))`, nesta ordem | 9:1, 9:9, 9:10, 10:1 (linhas e colunas comparadas como inteiros, não como texto) | Arq. §5.5; DT-033 |
| T-COL-09 | Ordem de arquivos por bytes: `d(E301,s(a.jus,1:1,1:2))` e depois `d(E301,s(B.jus,1:1,1:2))` | `B.jus` antes de `a.jus` (0x42 < 0x61), independentemente de locale | DOI-04; Arq. §7 |
| T-COL-10 | `to_list` não consome: reportar `A` = `d(E301,s(a.jus,5:1,5:2))`; `to_list`; reportar `B` = `d(E201,s(a.jus,1:1,1:2))`; `to_list` | Primeiro `[A]`, depois `[B; A]` | Arq. §5.5; DT-033 |
| T-COL-11 | A chave usa o **início** do span, não o fim: reportar A = `d(E301,s(a.jus,1:1,5:1))` e depois B = `d(E302,s(a.jus,2:1,2:2))` | A antes de B (A começa antes, embora termine depois) | Arq. §5.5 (linha e coluna **iniciais**); DOI-04; DT-040 |

O protocolo §3.2 exige a mesma ordem em todas as variantes, e a ordem única do coletor é a base disso.

---

## D. Lista de renderizadores — `Render` (U, `test_render.ml`; JC-M0-009b)

Mecanismo da DT-016: `Render.all` imutável e `Render.find`, sem `register`. Ordem `human`, `json` (DOI-01, DT-023). `find` compara nomes de forma exata (DOI-16, DT-034).

Os registros `renderer` contêm uma função. Compará-los com `=` levanta `Invalid_argument "compare: functional value"`, por isso os casos comparam pelo campo `name`.

| ID | Caso | Esperado | Fonte |
|---|---|---|---|
| T-REN-01 | `find "json"` | `Some r` com `r.name = "json"` | Arq. §5.5; Def. §10.2 |
| T-REN-02 | `find "inexistente"` | `None` | Arq. §5.5 |
| T-REN-03 | Nomes de `Render.all` sem repetição | Verdadeiro | DT-016; DT-020 |
| T-REN-04 | Presença de `human` e `json` em `all` e por `find` | Verdadeiro | DT-016; DT-020 |
| T-REN-05 | Para todo `r` em `all`, `(Option.get (find r.name)).name = r.name` | Verdadeiro | DT-016 |
| T-REN-06 | Lista exata e ordem dos nomes de `Render.all` no M0 | `["human"; "json"]`. O M5 atualiza este caso de forma visível | DT-016; DOI-01 |
| T-REN-07 | Comparação exata: `find "JSON"`, `find ""` e `find " json"` | `None` nos três | DOI-16 (DT-034) |
| T-REN-08 | Ligação entre nome e função: para `[d1005]` (fixture da seção E), `(Option.get (find "json")).render ~sources:(fun _ -> None)` produz exatamente o mesmo texto que `Render_json.render ~sources:(fun _ -> None)`, e `(Option.get (find "human")).render` o mesmo que `Render_human.render` | Igualdade byte a byte nos dois casos | DT-016; DOI-01; DT-044 (lacuna R7) |

---

## E. Renderizador `json` básico — `Render_json` (U, `test_render_json.ml`; JC-M0-009a)

Lembrete: este **não é a D3j** (DT-011). Pela DT-029 (EXP-04), as suas convenções passam a valer como base da D3j, e por isso os bytes exatos são fixados (T-JSON-17).

**Método de comparação:** `Yojson.Safe.from_string` sobre a saída e comparação estrutural com o valor esperado, depois de normalizar a ordem das chaves. A ordem das chaves e os bytes exatos são testados à parte (T-JSON-08, 16, 17).

**Fixture §10.5 (`d1005`):**
- código `E301`;
- mensagem `"type mismatch: expected 'Tez', found 'Nat'"`;
- span `s(vault.jus,26:26,26:27)`;
- `expected = Some "Tez"`, `found = Some "Nat"`;
- `notes = ["the left operand 'ctx.amount' has type 'Tez'"]`;
- `related = []`;
- `fixes`:
  - `{description="write the amount in mutez"; edits=[{span=s(vault.jus,26:26,26:27); text="5mutez"}]}`
  - `{description="write the amount in tez"; edits=[{span=s(vault.jus,26:26,26:27); text="5tz"}]}`

**Fixture completa (`dfull`):**
- código `E401`;
- mensagem `"match is not exhaustive: missing 'Cancelled'"`;
- span `s(escrow.jus,43:3,43:27)`;
- `expected = Some "A"`, `found = Some "B"`;
- `notes = ["n"]`;
- `related = [{rspan=s(escrow.jus,3:11,3:16); rmessage="'State' declared here"}]`;
- `fixes = [{description="add an arm"; edits=[{span=s(escrow.jus,43:27,43:27); text="| Cancelled => ..."}]}]`.

| ID | Caso | Esperado | Fonte |
|---|---|---|---|
| T-JSON-01 | Lista vazia | JSON `[]` | Def. §10.2 |
| T-JSON-02 | `[d1005]` | Lista com exatamente um objeto, estruturalmente igual ao objeto da Def. §10.5 (sem `related`; spans de `edits` sem `file`, porque são do mesmo arquivo). O objeto esperado é **extraído da definição em tempo de teste**: o primeiro bloco ` ```json ` depois do título `### 10.5`, até o fechamento ` ``` `. Se o bloco não for encontrado antes do próximo título, o caso falha (DT-042, K2) | Def. §10.2, §10.5 |
| T-JSON-03 | `severity` derivada | `d(W602,…)` → `"warning"`; `d(E301,…)` → `"error"` | Def. §10.1; Arq. §5.5 |
| T-JSON-04 | `expected`/`found` = `None` | Chaves ausentes | Def. §10.1; DOI-06 |
| T-JSON-05 | `notes` e `fixes` vazios | Chaves ausentes | DOI-06 (J1) |
| T-JSON-06 | Um `related` com `rspan = s(state.jus,3:11,3:16)` e `rmessage = "'State' declared here"` | `"related": [{"span": {"file":"state.jus",…}, "message": "'State' declared here"}]` | DOI-06 (J2, J3) |
| T-JSON-07 | Ordem do resultado: `[d(W602,…), d(E201,…)]` | A ordem dos objetos é a da lista recebida; o renderizador não reordena | Arq. §5.5; protocolo §3.2 |
| T-JSON-08 | Ordem das chaves do objeto de `d1005` | `code, severity, message, span, expected, found, notes, fixes`; em span, `file, start, end` | DOI-06 (J4) |
| T-JSON-09 | Determinismo: renderizar duas vezes o mesmo valor | Saídas idênticas byte a byte | Arq. §7; DT-020 |
| T-JSON-10 | Escapes: mensagem com `"`, `\`, quebra de linha, tabulação e NUL (`\000`) | Saída é JSON válido (todos os caracteres de 0x00 a 0x1F escapados); a leitura devolve a string original | RFC 8259 §7; DT-033 |
| T-JSON-11 | Texto não ASCII válido (mensagem `"invalid character '§'"`, exemplo de E001) | A leitura devolve a string original; a escolha entre UTF-8 literal e `§` não é testada | Def. §10.3; DOI-06 (J6) |
| T-JSON-12 | Sem `explanation` | Nenhum objeto tem a chave `explanation` | DT-011; Def. §10.1 |
| T-JSON-13 | Independência de `sources`: renderizar com `fun _ -> None` e com `fun _ -> Some "contract C"` | Saídas idênticas | Def. §10.1; DOI-06 |
| T-JSON-14 | Caminho relativo preservado: `file = "dir/vault.jus"` | `"file": "dir/vault.jus"` | Arq. §7; DT-028 |
| T-JSON-15 | Caminho absoluto preservado: `file = "/abs/vault.jus"` | `"file": "/abs/vault.jus"`, sem normalizar nem relativizar | Arq. §7; DT-028 |
| T-JSON-16 | Ordem de todas as chaves com `[dfull]` | Objeto: `code, severity, message, span, expected, found, notes, related, fixes`. `related[i]`: `span, message`. `fixes[i]`: `description, edits`. `edits[i]`: `span, text`. Span com arquivo: `file, start, end`. Span de edição do mesmo arquivo: `start, end`. Posição: `line, col` | DOI-06 (J4); DT-033 |
| T-JSON-17 | Bytes exatos de `[d1005]` | Exatamente o texto do bloco "Saída esperada de T-JSON-17", abaixo da tabela, seguido de um único `\n`: compacto, sem espaços fora das strings | DOI-06 (J5); DT-029 (EXP-04: base da D3j); DT-033 |
| T-JSON-18 | Uma correção com duas edições: `edits = [{span=s(a.jus,1:1,1:2); text="x"}; {span=s(a.jus,2:1,2:2); text="y"}]` | A ordem das edições é preservada (`"x"` antes de `"y"`) | Def. §10.1; DT-033 |
| T-JSON-19 | Edição em outro arquivo: diagnóstico em `a.jus` com uma edição de span `s(b.jus,1:1,1:2)` | O span dessa edição **inclui** `"file": "b.jus"` (ordem `file, start, end`); edições do mesmo arquivo continuam sem `file` | DOI-15 (DT-034) |
| T-JSON-20 | Igualdade estrutural de arquivos (DOI-15): diagnóstico em `"a.jus"` com uma edição cujo arquivo é `String.concat "" ["a"; ".jus"]`, o mesmo texto em outro objeto | O span dessa edição sai **sem** `file` (`start, end`). O caso também confere que os dois textos não são o mesmo objeto (`!=`) | DOI-15; DT-042 (lacuna J12) |

Saída esperada de T-JSON-17 (uma linha; quebrada aqui só para leitura, sem espaços nas junções):

```text
[{"code":"E301","severity":"error","message":"type mismatch: expected 'Tez', found 'Nat'","span":{"file":"vault.jus","start":{"line":26,"col":26},"end":{"line":26,"col":27}},"expected":"Tez","found":"Nat","notes":["the left operand 'ctx.amount' has type 'Tez'"],"fixes":[{"description":"write the amount in mutez","edits":[{"span":{"start":{"line":26,"col":26},"end":{"line":26,"col":27}},"text":"5mutez"}]},{"description":"write the amount in tez","edits":[{"span":{"start":{"line":26,"col":26},"end":{"line":26,"col":27}},"text":"5tz"}]}]}]
```

---

## E2. Renderizador `human` mínimo (U, `test_render_human.ml`; JC-M0-009b)

Versão mínima até o M5 (DT-016), com o conteúdo da DOI-13 (DT-023). O M5 substitui estes casos pelos testes cram do formato completo (arq. §9.4, §11.1), de forma visível na revisão.

| ID | Caso | Esperado | Fonte |
|---|---|---|---|
| T-HUM-01 | Lista vazia | String vazia | DOI-13 |
| T-HUM-02 | `[d1005]` | Exatamente `error[E301]: type mismatch: expected 'Tez', found 'Nat'\n  --> vault.jus:26:26\n` | DOI-13; Def. §11.4 (duas primeiras linhas do formato) |
| T-HUM-03 | Renderizar duas vezes o mesmo valor | Saídas idênticas byte a byte | Arq. §7; DT-020 |
| T-HUM-04 | `d(W602, s(a.jus,1:9,1:13))` | Primeira linha começa com `warning[W602]: ` | Def. §10.1; DOI-13 |
| T-HUM-05 | `[d(W602,s(a.jus,1:9,1:13)); d(E201,s(b.jus,1:1,1:2))]` | Exatamente `warning[W602]: m\n  --> a.jus:1:9\nerror[E201]: m\n  --> b.jus:1:1\n`: blocos na ordem recebida, sem linha em branco entre eles | Arq. §5.5; protocolo §3.2; DOI-13; DT-033 |
| T-HUM-06 | Independência de `sources` | Saídas iguais com `fun _ -> None` e `fun _ -> Some "contract C"` | DOI-13 |

Nota (DT-044): o span de `d1005` começa em 26:26, com linha igual à coluna, e por isso o T-HUM-02 não distingue uma troca de linha e coluna. Essa troca é coberta pelo T-HUM-05 (`a.jus:1:9`).

---

## E3. `Pipeline` mínimo (U, `test_pipeline.ml`; JC-M0-011)

| ID | Caso | Esperado | Fonte |
|---|---|---|---|
| T-PIPE-01 | Coerência com a lista de renderizadores | `Pipeline.renderer_names = List.map (fun r -> r.Render.name) Render.all`. Impede que surja uma segunda lista de nomes que divirja quando o M5 acrescentar as variantes | DT-022; DT-033 |

---

## F. CLI (C, `test/cli/`; JC-M0-011)

O `bin` acessa as bibliotecas só pelo `Pipeline` mínimo do `driver` (DT-019, DT-022). Os códigos 124 e 125 do Cmdliner são mapeados para 3 (DOI-07). Redirecionamentos:
- `2>/dev/null` isola o stdout;
- `>/dev/null` isola o stderr;
- a ausência de linhas de saída antes de `[3]` prova que o fluxo isolado está vazio.

| ID | Comando no `.t` | Esperado | Fonte |
|---|---|---|---|
| T-CLI-01 | `jus version 2>/dev/null` | Código 0; stdout mostra a versão da ferramenta e as da definição (`0.1-draft4`) e da arquitetura (`0.1-draft6` até a integração) | Arq. §7; DT-021 |
| T-CLI-02 | `jus version` | Exatamente as três linhas da DOI-07, sem nada no stderr | DOI-07; DT-021 |
| T-CLI-03 | `jus diagnostics --list 2>/dev/null` | Código 0; `human` e `json`, um por linha | Arq. §7, §11.1; DT-016 |
| T-CLI-04 | `jus diagnostics --list` | Exatamente `human\njson\n` | DOI-07; DOI-01 |
| T-CLI-05 | `jus nao-existe 2>/dev/null` e `jus nao-existe >/dev/null` | Primeiro: nenhuma linha, e `[3]` (stdout vazio). Segundo: a mensagem curta em inglês no stderr, e `[3]`. O texto da mensagem é congelado na revisão da JC-M0-011 | Arq. §7; DOI-07; DT-033 (C1) |
| T-CLI-06 | `jus check x.jus`, `jus run x.scenario`, `jus ast x.jus --json`, cada um com `>/dev/null 2>&1` | `[3]` nos três. Caso temporário, atualizado de forma visível no M1/M4 | Arq. §11.1; §7 |
| T-CLI-07 | `jus >/dev/null 2>&1` (sem argumentos) | `[3]` | DOI-07 |
| T-CLI-08 | `jus diagnostics >/dev/null 2>&1` (sem `--list`) | `[3]` | DOI-07 |
| T-CLI-09 | `jus version extra` e `jus version --opcao-inexistente`, com `>/dev/null 2>&1` | `[3]` nos dois | Arq. §7; DOI-07 |
| T-CLI-10 | Revisão das saídas congeladas | Nenhum `.t` contém `$TESTCASE_ROOT`, `/nix/store`, `/workspaces`, datas ou horas (o cram mostra um caminho absoluto vazado como `$TESTCASE_ROOT`) | Arq. §7; DT-020; DT-033 |
| T-CLI-11 | `jus --help=plain >/dev/null` e `jus version --help=plain >/dev/null` | Nenhuma linha e código 0 nos dois. O texto da ajuda não é congelado: depende do Cmdliner; `=plain` evita paginador e terminal | DOI-07; DT-033 |
| T-CLI-12 | `jus --version >/dev/null 2>&1` | `[3]`: não há `~version` no `Cmd.info`, e a versão sai só por `jus version` | DOI-07; DT-033 |
| T-CLI-13 | `jus diagnostics --list extra >/dev/null 2>&1` | `[3]` | Arq. §7; DOI-07; DT-033 |
| T-CLI-14 | `jus vers >/dev/null 2>&1` e `jus diagnostics --li >/dev/null 2>&1` | `[3]` nos dois: comandos e opções abreviados são rejeitados. Protege o harness do experimento contra uma versão futura do Cmdliner que aceite abreviações, cujo significado mudaria quando o M1 acrescentasse comandos (verificado no Cmdliner 2.1.1 em 28/11/2026) | Arq. §7; DOI-07; DT-045 |
| T-CLI-15 | `jus version >&- 2>/dev/null` e `jus diagnostics --list >&- 2>/dev/null` | `[3]` nos dois: uma falha de gravação no stdout é erro interno, nunca o código 2 com que o runtime do OCaml sai numa exceção não tratada (na §7, 2 significa expectativa de cenário falhada). `>&-` (stdout fechado) é POSIX; `/dev/full` não existe no macOS, previsto no flake. **Limitação** (verificada em 28/11/2026): com o stdout fechado, a gravação falha com `EBADF`, e o runtime descarta o buffer; por isso a parte do `diagnostics --list` já passava antes da correção. A falha com o buffer mantido (`ENOSPC`, por `/dev/full`), em que o `diagnostics --list` saía com 2, não é coberta pelo cram e é conferida pela V-19 | Arq. §7; DT-047 (N1) |
| T-CLI-16 | `jus --help=plain`, `jus version --help=plain` e `jus diagnostics --help=plain`, cada um filtrado para os números da seção `EXIT STATUS` | Exatamente `0` e `3`, um por linha, nos três: a ajuda documenta os códigos da §7 que o M0 usa, e não os 123, 124 e 125 padrão do Cmdliner. Só os números são congelados; o texto da ajuda continua não congelado (T-CLI-11) | Arq. §7; DOI-07; DT-047 (N2) |

---

## G. Verificações de revisão (V)

Todas por `nix develop --no-write-lock-file --command …` (DT-003, DT-027).

| ID | Verificação | Comando ou método | Fonte |
|---|---|---|---|
| V-01 | Build sem erros nem avisos | `dune build 2>&1` (perfil `dev`) | AGENTS regra 7; Arq. §11.1 |
| V-02 | Suíte completa | `dune test --force`; registrar a contagem do Alcotest por executável e o número de arquivos cram | AGENTS regra 7 |
| V-03 | Grafo de bibliotecas igual ao da DT-019 | Para cada biblioteca, as dependências internas declaradas no `dune` e as resolvidas por `dune describe workspace` são **iguais** às da tabela abaixo, nem a menos, nem a mais. `bin` só de `driver` (mais `cmdliner`) | DT-019; DT-020; Arq. §4; AGENTS regra 4 |
| V-04 | Estado global mutável e operações proibidas | Buscar no nível superior `ref`, `mutable`, `Hashtbl.create`, `Array.make`, `Queue`, `Stack`, `Buffer.create`; e em todo o código `Random`, `Obj.`, `Marshal`. Só o estado interno de `Collector.c` é admitido; `Render.all` é imutável | Arq. §3; AGENTS regra 5; DT-016; DT-033 |
| V-05 | Dependências externas | Só bibliotecas do flake (DT-007); nada de Core/Base nem `str`; lista por componente conforme a DOI-14 | Arq. §3; AGENTS regra 2; DT-019 |
| V-06 | Sem paralelismo nem efeitos | Buscar `Domain`, `Effect`, `Thread` | Arq. §3 |
| V-07 | Formatação | `dune build @fmt` sem diferenças | Arq. §3; DOI-11 |
| V-08 | Arquivos protegidos intactos | `git status --short` e `git diff --stat` sem `flake.*`, `.github/`, `AGENTS.md`, `CLAUDE.md`, `docs/`, `test/conformance/`, `test/contracts/` | AGENTS regra 1; DT-006; DT-001 |
| V-09 | Códigos só do catálogo | Nenhum código fora de `Code.t` em mensagens ou testes | AGENTS regra 6 |
| V-10 | Isolamento dos renderizadores | `Render*` usam só `Diagnostic`, `Code` e `Loc`; `diagnostics` depende só de `loc` (e `yojson`) | Arq. §5.5; protocolo §3; DT-015 |
| V-11 | Interface de `Loc` | `lib/loc/loc.mli` declara só `pos`, `span` e `merge`; não há `none`, `dummy` nem outros valores; o `dune` de `loc` não tem `libraries`; o `.mli` documenta base 1, colunas em bytes, `stop` exclusivo, a pré-condição `start ≤ stop` e a exceção de `merge` | DT-015; Def. §10.1; DOI-03; DT-033 |
| V-12 | Configuração do dune | `dune-project` contém `(lang dune 3.21)` e `(implicit_transitive_deps false)` | DT-019; DT-020 |
| V-13 | Determinismo das saídas | (i) Rodar `jus version` e `jus diagnostics --list` duas vezes e comparar por `cmp`. (ii) `dune test --force` duas vezes, com o mesmo resultado; compara-se o **resultado** (linhas `[OK]`/`[FAIL]` e contagem), não a saída bruta, porque o Alcotest imprime um identificador de execução aleatório e um caminho absoluto (OBS-01). (iii) `OCAMLRUNPARAM=R dune test --force`, com o mesmo resultado: tabelas de hash aleatorizadas não podem mudar nenhuma saída. (iv) Nenhuma saída depende da ordem de iteração de `Hashtbl`. **Atenção (DT-053):** `dune test --force` reexecuta os testes de unidade, mas não os cram cujas dependências não mudaram, e o ambiente (`OCAMLRUNPARAM`) não é dependência. Em (ii) e (iii), os cram só são de fato repetidos com `dune clean` antes de cada execução | Arq. §7; DT-020; DT-033 (C3); DT-053 |
| V-14 | Sem interfaces antecipadas | Em `lib/syntax/`, `lib/typing/`, `lib/interp/` e `lib/scenario/` só existe o arquivo `dune` (VER-DOI10: o dune aceita bibliotecas sem módulos); não há `Ast`, `Parse`, `Types`, `Env`, `Declare`, `Typecheck`, `Tast`, `Builtins_sig`, `Value`, `Builtins`, `Eval`, `Ledger`, `Scenario_ast` nem `Runner`; `Code` não tem `explanation` | DT-018; DT-029 |
| V-15 | `compiler-libs` não ligada | Nenhum `dune` declara `compiler-libs` (colisão com `Types`, `Env`, `Parse`, `Lexer`, `Parser` sob `(wrapped false)`) | DOI-09 |
| V-16 | Interfaces primeiro | Todo módulo `.ml` de `lib/` tem `.mli`, revisado antes da implementação | DT-018; DT-032; DT-033 |
| V-17 | Rastreabilidade mecânica | Cada ID de caso das seções A a F (`T-…-nn`, exceto T-CODE-08, que é do M5) aparece **exatamente uma vez** como nome de teste nos arquivos de `test/unit/` e `test/cli/`, no arquivo previsto na tabela H.3; nenhum ID de teste fica fora da especificação | DT-033; DT-036 |
| V-18 | `renderer_names` derivado de `Render.all` | Em `lib/driver/pipeline.ml`, `renderer_names` é calculado a partir de `Render.all` (por exemplo, `List.map (fun r -> r.Render.name) Render.all`), nunca uma lista literal. O T-PIPE-01 não distingue as duas formas enquanto `Render.all` não mudar: uma lista literal é um mutante equivalente esperado, verificado só na revisão | DT-022; DT-045 (P5) |
| V-19 | Falha de gravação com o buffer mantido | Num sistema com `/dev/full` (Linux): `jus version >/dev/full 2>/dev/null; echo $?` e `jus diagnostics --list >/dev/full 2>/dev/null; echo $?` imprimem `3` nos dois. Complementa o T-CLI-15: com o stdout fechado (`>&-`), o runtime do OCaml descarta o buffer, e a parte do `diagnostics --list` passa mesmo sem o tratamento da falha de gravação; com `/dev/full` (`ENOSPC`), o buffer é mantido, e sem o tratamento o processo sai com 2. Fica fora do cram porque `/dev/full` não existe no macOS, previsto no flake | Arq. §7; DT-047 (N1); DT-048 |

**Tabela de referência de V-03 (DT-019):**

| Biblioteca | Dependências internas diretas |
|---|---|
| `loc` | — |
| `diagnostics` | `loc` |
| `syntax` | `loc`, `diagnostics` |
| `typing` | `loc`, `syntax`, `diagnostics` |
| `interp` | `loc`, `diagnostics`, `typing` |
| `scenario` | `loc`, `diagnostics`, `syntax`, `typing`, `interp` |
| `driver` | `diagnostics`, `syntax`, `typing`, `scenario` |
| `bin` (executável) | `driver` (externa: `cmdliner`) |

Verificado na JC-M0-004 (28/11/2026): igual à tabela.

---

## H. Rastreabilidade

### H.1 Requisito → caso

| Requisito do M0 | Origem | Casos |
|---|---|---|
| `dune build` e `dune test` passam | Arq. §11.1; AGENTS regra 7 | V-01, V-02 |
| Completude de `Code.all` (contra a definição e contra o tipo) | Arq. §5.5, §11.1; DT-020 | T-CODE-01 a 03, T-CODE-09 |
| `Code` (`to_string`, `severity`, `all`; `explanation` no M5) | Arq. §5.5; DT-018; DT-029 | T-CODE-04 a 07, V-14 |
| `Loc` em biblioteca própria, interface exclusiva, `merge` | DT-015; DOI-03 | T-LOC-01 a 09, V-11, V-03 |
| `Diagnostic` (registro §10.1) | Arq. §5.5 | Indiretamente: T-COL-*, T-JSON-02 a 06, 16 a 19, T-HUM-02 e 05 |
| Caminhos preservados como recebidos | Arq. §7; DT-028 | T-JSON-14, 15, T-LOC-09 |
| `Collector` (ordenação, estabilidade, não consumo, sem estado global) | Arq. §5.5, §3; DOI-04 | T-COL-01 a 11, V-04 |
| `Render.all` imutável, `find` exato e ligação nome–função | DT-016; DOI-16; DT-044 | T-REN-01, 02, 05, 07, 08, V-04 |
| Unicidade dos nomes em `Render.all` | DT-016; DT-020 | T-REN-03 |
| Presença de `human` e `json` | DT-016; DT-020 | T-REN-04, T-CLI-03 |
| Ordem determinística de `Render.all` | DT-016; DOI-01 | T-REN-06, T-CLI-04, T-PIPE-01 |
| Renderizador `json` (não D3j; base da D3j) | Def. §10.2, §10.5; DT-011; DT-029 | T-JSON-01 a 20 |
| `human` mínimo | DT-016; DOI-13 | T-HUM-01 a 06 |
| `Pipeline` mínimo coerente com `Render.all` | DT-022 | T-PIPE-01 |
| CLI `version`, `diagnostics --list`, códigos de saída | Arq. §7, §11.1; DOI-07; DT-047 | T-CLI-01 a 16, V-19 |
| CLI só pelo `driver` | DT-019; DT-022 | V-03, T-CLI-01 a 04 |
| Arquivos dune conforme o grafo; transitivas desligadas; `lang 3.21` | DT-019; DT-020 | V-03, V-12 |
| Externas declaradas diretamente; só do flake; sem `compiler-libs` | DT-007; DT-019; DOI-09 | V-05, V-15 |
| Dune de todas as bibliotecas; sem interfaces antecipadas; interfaces primeiro | DT-018; DT-032 | V-03, V-14, V-16 |
| Determinismo das saídas | Arq. §7; DT-020 | T-COL-07, T-JSON-09, 17, T-HUM-03, T-CLI-*, V-13 |
| Estado global, paralelismo, formatação | Arq. §3 | V-04, V-06, V-07 |
| Testes protegidos, flake, AGENTS e docs intactos | AGENTS regra 1; DT-001; DT-006 | V-08 |
| Correspondência literal entre especificação e testes | DT-033; DT-036 | V-17 |

### H.2 Decisão → artefatos afetados

| Decisão | Fichas | Casos e verificações |
|---|---|---|
| DT-015 (Loc) | JC-M0-004, 006 | T-LOC-*, V-03, V-10, V-11 |
| DT-016 (Render) | JC-M0-009a, 009b, 011 | T-REN-*, T-HUM-*, T-CLI-03/04, V-04 |
| DT-017 (igualdade) | Nenhuma no M0 (M2) | Nenhum no M0 |
| DT-018 (interfaces por marco) | JC-M0-004, 010, 012 | V-14, V-16; seção J |
| DT-019 (grafo e dune) | JC-M0-004, 006 a 011, 012 | V-03, V-05, V-12; `dune` dos testes |
| DT-020 (critérios) | JC-M0-002, 012 | T-CODE-01, 09, T-REN-03/04, V-03, V-12, V-13 |
| DT-021 (prevalência transitória) | JC-M0-004 em diante; 013 | T-CLI-01/02 |
| DT-022 (`Pipeline` mínimo) | JC-M0-011 | T-PIPE-01, T-CLI-01 a 04, V-03 |
| DT-023 (DOI aprovadas) | JC-M0-004 a 011 | Casos que citam DOI-01, 03 a 14; V-15 |
| DT-028 (caminhos) | JC-M0-006, 009 | T-JSON-14, 15, T-LOC-09 |
| DT-029 (EXP-03, EXP-04) | JC-M0-007, 009 | T-CODE-08 fora do M0; T-JSON-17 |
| DT-033 (revisão da especificação) | JC-M0-005 (absorvida), 006 a 011, 012 | T-CODE-09, T-LOC-07 a 09, T-COL-08 a 10, T-REN-07, T-JSON-16 a 18, T-HUM-05, T-PIPE-01, T-CLI-05, 10 a 13, V-02, V-04, V-11, V-13, V-16 |
| DT-034 (DOI-15, DOI-16) | JC-M0-009a, 009b | T-JSON-19, T-REN-07 |
| DT-040 (revisão da 008; divisão da 009) | JC-M0-008, 009a, 009b | T-COL-11; spans do T-COL-03, 04 e 08; H.3 |
| DT-042 (revisão da 009a) | JC-M0-009a | T-JSON-20; T-JSON-02 extraído da definição |
| DT-044 (revisão da 009b) | JC-M0-009b | T-REN-08; nota no T-HUM-02 |
| DT-045 (revisão da ficha da 011) | JC-M0-011 | T-CLI-14; V-18 |
| DT-047 (revisão da JC-M0-011) | JC-M0-011 | T-CLI-15, T-CLI-16 |
| DT-048 (aceite da JC-M0-011) | JC-M0-011, 012 | V-19; H.3 da JC-M0-012 |

### H.3 Caso → tarefa de transcrição (DT-033)

| Tarefa | Arquivos de teste | Casos | Também cria ou altera |
|---|---|---|---|
| JC-M0-006 (`Loc`) | `test/unit/test_loc.ml` | T-LOC-01 a 09 | Cria `test/unit/dune` |
| JC-M0-007 (`Code`) | `test/unit/test_code.ml` | T-CODE-01 a 07, 09 | `test/unit/dune` (nome e `deps` da definição) |
| JC-M0-008 (`Diagnostic`, `Collector`) | `test/unit/test_collector.ml` | T-COL-01 a 11 | `test/unit/dune` |
| JC-M0-009a (`json`) | `test/unit/test_render_json.ml` | T-JSON-01 a 20 | `test/unit/dune` (acrescenta `yojson`) |
| JC-M0-009b (`human` e `Render`) | `test/unit/test_render_human.ml`, `test/unit/test_render.ml` | T-HUM-01 a 06, T-REN-01 a 08 | `test/unit/dune` |
| JC-M0-011 (CLI) | `test/unit/test_pipeline.ml`; `test/cli/version.t`, `diagnostics_list.t`, `usage.t` | T-PIPE-01, T-CLI-01 a 16 | `test/unit/dune` (`driver`); cria `test/cli/dune` |
| JC-M0-012 (validação) | — | V-01 a V-19 | — |

Se a JC-M0-006 e a JC-M0-007 forem feitas em paralelo, a que terminar primeiro cria o `test/unit/dune`, e a outra o altera.

## I. Resumo de prontidão

- **79 casos de teste e 19 verificações, todos F:**
  - T-CODE-01 a 07 e 09 (T-CODE-08 passa ao M5);
  - T-LOC-01 a 09;
  - T-COL-01 a 11;
  - T-REN-01 a 08;
  - T-JSON-01 a 20;
  - T-HUM-01 a 06;
  - T-PIPE-01;
  - T-CLI-01 a 16;
  - V-01 a V-19.
- **Depende de revisão humana:**
  - a aprovação desta especificação (LOCAL-04; §11.2);
  - os textos exatos que só aparecem ao escrever os testes cram (por exemplo, a mensagem de erro de uso), congelados na revisão da JC-M0-011.
- **Questões abertas fora do M0, sem efeito sobre estes casos:** M1-01 (UTF-8 inválido no código-fonte) e M1-02 (caminhos que não são UTF-8 no JSON).

## J. Fora de escopo do M0 (não antecipar)

`Code.explanation` (M5; DT-029). Também fora:
- casos de conformidade (§9.2), contratos de referência e cenários (§9.3);
- lexer e limites de tez, `Ast` e `Parse` (M1);
- `Types`, `Env` e `has_equality` (M2; DT-017);
- `Typecheck`, `Tast` e `Builtins_sig` (M3);
- aritmética (R004/R005/R007), ordem de `VMap` e demais módulos de `interp` e `scenario` (M4);
- exaustividade de `match` e distância de edição (§9.4; M1 a M5);
- renderizador `human` completo (§11.4) e variantes D0–D3j (protocolo §3), no M5;
- tratamento de UTF-8 inválido no código-fonte e em caminhos (M1-01, M1-02).

## Histórico

- Versão 1 (27/11/2026, JC-M0-003): especificação inicial, com 27 casos F e 10 verificações (`specs/historico/M0-testes-v1.md`).
- Versão 2 (28/11/2026), após as DT-015 a 020: renderizadores revistos, `human` mínimo, V-11 a V-14, matriz decisão → artefatos (`specs/historico/M0-testes-v2.md`).
- Versão 3 (28/11/2026), após as DT-021 a 032: todos os casos passam a F; `explanation` no M5; caminho absoluto; V-15 (`specs/historico/M0-testes-v3.md`).
- Versão 4 (28/11/2026), após a revisão técnica aprovada (DT-033) e as DT-034:
  - **C1:** casos de CLI com redirecionamento explícito; seção F corrigida (o cram mistura stdout e stderr);
  - **C2:** testes transcritos na tarefa de cada módulo (H.3), com a JC-M0-005 absorvida;
  - **C3:** `dune test --force` em V-02 e V-13, mais a rodada com `OCAMLRUNPARAM=R`;
  - **C4:** novo T-CODE-09 (completude do tipo);
  - casos novos: T-LOC-07 a 09, T-COL-08 a 10, T-REN-07 (DOI-16), T-JSON-16 a 19 (T-JSON-19: DOI-15), T-PIPE-01, T-CLI-11 a 13;
  - casos ampliados ou tornados exatos: T-CODE-06, T-LOC-05, T-JSON-10, T-HUM-05, T-CLI-05, T-CLI-10;
  - V-04, V-06 e V-11 ampliadas; V-14 atualizada pela VER-DOI10; nova V-16;
  - ajustes editoriais: comparação por nome em `Render`, `deps` do oráculo, um executável por arquivo, status sem resíduos de D/B;
  - de 57 casos e 15 verificações para 73 casos e 16 verificações.
- Versão 4.1 (28/11/2026, DT-036): nova V-17 (rastreabilidade mecânica) e esclarecimento da V-13 (ii) (OBS-01). Nenhum caso de teste mudou. Versão 4 preservada em `specs/historico/M0-testes-v4.md`.
- Versão 4.2 (28/11/2026, DT-040), com a revisão técnica da JC-M0-008:
  - novo **T-COL-11**: o mutante M7, que ordena pelo fim do span, sobrevivia aos 10 casos;
  - spans do T-COL-03, 04 e 08 explicitados (antes só o início era dado, e o complemento ficava com quem transcrevia);
  - tabela H.3 dividida entre a JC-M0-009a (`json`) e a JC-M0-009b (`human` e `Render`).
  - De 73 para 74 casos. Versão 4.1 preservada em `specs/historico/M0-testes-v4.1.md`.
- Versão 4.3 (28/11/2026, DT-042), com a revisão técnica da JC-M0-009a:
  - novo **T-JSON-20**: o mutante J12 (`==` no lugar de `String.equal` na DOI-15) sobrevivia, porque nos testes os nomes de arquivo iguais eram a mesma constante;
  - **T-JSON-02** passa a extrair o objeto esperado da definição §10.5 em tempo de teste (K2), em vez de uma cópia;
  - de 74 para 75 casos. Versão 4.2 preservada em `specs/historico/M0-testes-v4.2.md`.
- Versão 4.4 (28/11/2026, DT-044), com a revisão técnica da JC-M0-009b:
  - novo **T-REN-08**: o mutante R7 (a entrada `json` de `Render.all` apontando para `Render_human.render`) sobrevivia, porque os T-REN conferiam só os nomes;
  - nota no T-HUM-02 (insensível à troca de linha e coluna, coberta pelo T-HUM-05);
  - de 75 para 76 casos. Versão 4.3 preservada em `specs/historico/M0-testes-v4.3.md`.
- Versão 4.5 (28/11/2026, DT-045), com a revisão técnica da ficha da JC-M0-011:
  - novo **T-CLI-14** (abreviações de comandos e opções rejeitadas);
  - nova **V-18** (`renderer_names` derivado de `Render.all`; a lista literal seria mutante equivalente do T-PIPE-01);
  - de 76 para 77 casos e de 17 para 18 verificações. Versão 4.4 preservada em `specs/historico/M0-testes-v4.4.md`.
- Versão 4.6 (28/11/2026, DT-047), com a revisão técnica da JC-M0-011:
  - novo **T-CLI-15** (N1): uma falha de gravação no stdout saía com 2, o código de expectativa de cenário falhada; deve sair com 3;
  - novo **T-CLI-16** (N2): a ajuda documentava os códigos 123, 124 e 125 do Cmdliner, que o `jus` nunca devolve; fortalece o T-CLI-11, que só confere o código de saída da ajuda;
  - N3 (SIGPIPE, código 141 com o pipe fechado) mantido de propósito e documentado no `bin/main.ml`, sem caso de teste;
  - de 77 para 79 casos; 18 verificações. Versão 4.5 preservada em `specs/historico/M0-testes-v4.5.md`.
- Versão 4.7 (28/11/2026, DT-048), no aceite da JC-M0-011:
  - nova **V-19** (falha de gravação no stdout com o buffer mantido, por `/dev/full`), que cobre a limitação do T-CLI-15;
  - H.3: a JC-M0-012 passa a listar V-01 a V-19 (a tabela estava em V-01 a V-16 desde a versão 4);
  - 79 casos; de 18 para 19 verificações. Versão 4.6 preservada em `specs/historico/M0-testes-v4.6.md`.
- Versão 4.8 (28/11/2026, DT-053), no aceite da JC-M0-012:
  - V-13: ressalva de que `dune test --force` não reexecuta os cram cujas dependências não mudaram, e de que a repetição deles em (ii) e (iii) exige `dune clean` antes (OBS-02 da JC-M0-012; proposta A2 da DT-052);
  - nenhum caso de teste mudou; 79 casos e 19 verificações. Versão 4.7 preservada em `specs/historico/M0-testes-v4.7.md`.
