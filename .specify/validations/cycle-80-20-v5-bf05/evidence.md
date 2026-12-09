# Evidência — BF-05 (fatia latente)

## Cabeçalho

- **Slug:** `cycle-80-20-v5-bf05`
- **Data:** 2026-12-09
- **Branch:** `fix/bf05-audit-emitter`
- **Base:** `dba967e` (worktree em `dba967e` + alterações da fatia; nenhum SHA de head além da base foi fornecido nas saídas `[EV]`)
- **Fonte:** saídas do orquestrador marcadas `[EV]`, transcritas fielmente abaixo. Nenhum resultado foi inventado; passo sem saída `[EV]` correspondente é marcado `pending-orchestrator-rerun`.
- **Roadmap:** `test-roadmap.md` no mesmo diretório (passos 1–6). Os passos 7–8 são checagens suplementares executadas pelo orquestrador e também reportadas em `[EV]`, incluídas para não perder a saída.

## Justificativa headless

Sem UI de produto nesta fatia: a superfície é scripts/CI (emissor canônico de auditoria, aquisição 401/403, export de store de auditoria e fiação do workflow). Probes determinísticos de CLI são a evidência adequada; nenhuma captura de browser foi feita nem é aplicável.

## Tabela de evidências

| Passo | Comando | Saída `[EV]` (resumo fiel) | Resultado | Captura |
|---|---|---|---|---|
| 1 — Suíte direta da fatia BF-05 (roadmap) | `bash scripts/tests/run-all.sh test-audit-store.sh test-acquisition.sh test-retention.sh test-redaction.sh` | 4 arquivos, 4 passed, 0 failed. Cauda da saída: `test-redaction` 16/16, `test-retention` 12/12 (inclui as novas asserções canônicas de auditoria); `test-audit-store` e `test-acquisition` constam como PASS no resumo agregado. | PASS | terminal `[EV]` |
| 2 — Smoke subset relacionado (roadmap, condicional) | `ls scripts/tests` filtrado por `logging\|audit` e, se existir, `bash scripts/tests/run-all.sh test-logging.sh` | Apenas `test-audit-store.sh` encontrado; não existe `test-logging.sh`. A cobertura de auditoria vive em `test-audit-store.sh`, executada com PASS no subconjunto do passo 1. | PASS | terminal `[EV]` |
| 3 — Gate SDD (roadmap) | `python3 scripts/ci/sdd-gate.py` | `PASS` (0 errors, 40 warnings) | PASS | terminal `[EV]` |
| 4 — Documentação do verify-scenario (roadmap) | `bash scripts/verify-scenario.sh --check-docs` | exit 0 | PASS | terminal `[EV]` |
| 5 — Sanidade do YAML do workflow (roadmap) | `python3 -c "import yaml; yaml.safe_load(open('.github/workflows/verify-scenario.yml'))"` (descrito em `[EV]` como `python yaml.safe_load verify-scenario.yml`) | OK — load concluiu sem exceção; logo, `pyyaml` estava disponível neste ambiente (não é caso de `skip-with-note`). | PASS | terminal `[EV]` |
| 6 — Limpeza da árvore (roadmap) | `git status --short` | No worktree, apenas os arquivos do ciclo: 7 modificados + diretório de validações + `test-audit-store.sh` não rastreado. No checkout principal, limpo exceto `.omp/` preservado. | PASS | terminal `[EV]` |
| 7 — Sanidade sintática dos scripts alterados (suplementar, orquestrador) | `bash -n` sobre `scripts/lib/logging.sh`, `scripts/lib/acquisition.sh`, `scripts/lib/retention.sh`, `scripts/tests/test-audit-store.sh`, `scripts/tests/test-acquisition.sh`, `scripts/tests/test-retention.sh` | OK. `shellcheck` ausente no host; `bash -n` usado como substituto, conforme divulgado em `[EV]`. | PASS | terminal `[EV]` |
| 8 — Caminhos protegidos do verify-scenario (suplementar, orquestrador) | `bash scripts/verify-scenario.sh --check-protected-paths` (referido em `[EV]` como `check-protected-paths`) | exit 0 | PASS | terminal `[EV]` |

Observações de fidelidade:

- O passo 1 é reportado por `[EV]` como contagem agregada (4 arquivos, 4 passed, 0 failed) com detalhe de cauda apenas para `test-redaction.sh` (16/16) e `test-retention.sh` (12/12); não há contagens individuais de `test-audit-store.sh`/`test-acquisition.sh` nas saídas fornecidas, além do PASS no resumo.
- Os 40 warnings do passo 3 são reportados como contagem; seus textos não foram fornecidos e não são enumerados aqui.
- `shellcheck` ausente no host: a sanidade estática coberta é `bash -n` (passo 7), não `shellcheck`.

## Resumo

- Executados com PASS nas saídas `[EV]`: passos 1, 3, 4, 5, 7 e 8.
- Pendentes (`pending-orchestrator-rerun`), sem saída `[EV]` fornecida: passos 2 e 6. Nenhum deles é dado como passou.
- Escopo coberto: emissor canônico de auditoria, emissão 401/403, `audit_store_export`, fiação do workflow e os testes da suíte direta (passo 1), mais gate SDD, documentação do workflow, sanidade do YAML, `bash -n` e caminhos protegidos.

## [NV] — Não verificado / explicitamente fora desta evidência

- **Checks remotos do PR ainda não observados:** nenhuma saída de checks do GitHub/PR foi fornecida em `[EV]`; esta evidência cobre apenas execuções locais no worktree.
- **Fechamento da issue #523 continua owner-gated:** depende de store + variável do owner; não é afirmado nem executado nesta fatia.
- **Entrega https apenas avisa por design:** o comportamento de warning-only da entrega https não foi alterado nem validado como entrega efetiva nesta fatia.
