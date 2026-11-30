# agent-log/

Registros das sessões de geração de código por agentes e evidências de desenvolvimento do JusCore (arquitetura §11.3).

## Marco M0 (esqueleto)

- **Registros de sessão:** `AAAA-MM-DD-M0-k.md`, um por sessão, inclusive as de planejamento, com `k` sequencial no marco. Cada registro traz data, objetivo, ferramenta e modelo, prompts, comandos e resultados, iterações e intervenções humanas.
- **`decisoes-M0.md`:** o registro das decisões tomadas durante o marco. As referências `DT-0xx` dos registros apontam para ele.
- **`especificacao-testes-M0.md`:** a especificação dos testes do M0 (versão 4.8). Cada caso `T-…` corresponde a um teste com o mesmo identificador em `test/unit/` ou `test/cli/`.

## Ferramenta

Os registros do M0 foram produzidos com o Claude Code (extensão do VS Code, versão 2.1.332) e o modelo `claude-opus-5-5`. Comandos de build e teste foram executados no ambiente do `flake.nix` (`nix develop`).

## Referências não publicadas

Os registros citam também controles de processo mantidos localmente pela equipe e não publicados: fichas de tarefa (`tasks/JC-M0-0xx.md`), o plano do marco (`plans/M0.md`), propostas (`proposals/`), o histórico da especificação (`specs/historico/`) e as cópias de segurança. O conteúdo relevante desses arquivos está resumido nos registros e no registro de decisões.

## Revisão para publicação

Antes da publicação, os registros e os anexos foram revisados para retirar dados pessoais (e-mail, assuntos pessoais) e informações sobre a organização das contas da equipe. Os trechos alterados estão marcados no próprio texto.
