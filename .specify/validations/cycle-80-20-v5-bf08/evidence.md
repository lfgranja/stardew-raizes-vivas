# Evidência — cycle-80-20-v5-bf08 (fechamento BF-08)

| Campo | Valor |
|---|---|
| slug | `cycle-80-20-v5-bf08` |
| session_id | `20261209T031723Z-lrv-orchestration-v5` |
| branch | `fix/bf08-bug-closures` |
| base | `origin/dev` em `d39a6d8` |
| data | 2026-12-09 |

## Superfície headless — justificativa

Este projeto é um mod SMAPI, sem UI de produto própria executável neste ciclo: a
lógica verificável é exercida por sondas determinísticas de terminal (CLI).
Portanto `browser-use`/`computer-use` foram dispensados: cada passo tem comando
exato, saída de terminal observada e veredito binário PASS/FAIL, sem depender de
estado gráfico, de save de jogo ou de interação manual.

## Declarações de honestidade

- **Nenhum código de produção foi alterado por este fechamento** (comportamento
  preservado): este ciclo é docs-only — backfills retrospectivos de
  `fix.md`/`test.md`/`assessment.md` dos 7 bugs BF-08, rotulados como
  retrospectivos, nunca como contemporâneos.
- Todas as saídas abaixo foram fornecidas pelo orquestrador como `[EV]`
  (2026-12-09) e são transcritas fielmente; nenhuma saída foi inventada.
- O bundle `evidence-bundle-run-20261122T040544Z-738e` **não está presente neste
  checkout** (gitignored): declarado aqui, ele não é usado como prova.
- [NV]: checks remotos do PR ainda não observados.
- PR #844 mergeado pelo SWE (merge commit `47e43de`, 2026-12-09T03:19:09Z), antes deste arquivo ser commitado no PR #846; substituído pelo PR de promoção #847 para a janela BF-08.

## Passos

| Passo | Comando/Ação | Saída observada | PASS/FAIL | Captura |
|---|---|---|---|---|
| 1. Build Release com SonarAnalyzer (oráculo S3776) | `GamePath=/home/luis/stardew-assemblies dotnet build LivingRoots/LivingRoots.csproj -c Release -m:1` | `Build succeeded`, 1 `Warning(s)` (apenas a nota de TFM targets do `System.Collections.Immutable` 11.0.0), 0 `Error(s)` — `[EV]` 1 do orquestrador (2026-12-09). Oráculo: `SonarAnalyzer.CSharp` 10.38.0.16364 no `.csproj` + `TreatWarningsAsErrors` em `Directory.Build.props`; sem S3776 | PASS | terminal `[EV]` do orquestrador, transcrito fielmente |
| 2. Testes dirigidos de invalidação de cache de visualização | `dotnet test` com filtro `VisualizationCacheInvalidationInvariantsTests` | `Passed 5/5` — `[EV]` 2 do orquestrador (2026-12-09) | PASS | terminal `[EV]` do orquestrador, transcrito fielmente |
| 3. CodeQL pós-correção | `gh run view 41269515115` | conclusão `success` — `[EV]` 3 do orquestrador (2026-12-09) | PASS | terminal `[EV]` do orquestrador, transcrito fielmente |
| 4. SonarCloud no commit-base | `gh api` check-runs no commit `d39a6d8`, selecionar `SonarCloud Code Analysis` | `[success]` — `[EV]` 4 do orquestrador (2026-12-09) | PASS | terminal `[EV]` do orquestrador, transcrito fielmente |
| 5. Existência das funções Gate 3 | `grep` de definições em `scripts/lib/save.sh` e `scripts/lib/signals.sh` | `save_prepare` em `scripts/lib/save.sh:180`; `signals_capture` em `scripts/lib/signals.sh:441` — `[EV]` 5 do orquestrador (2026-12-09, grep do orquestrador); demais funções Gate 3 conforme linhas de scout registradas em `.specify/bugs/gate3-capture-path/` | PASS | terminal `[EV]` do orquestrador, transcrito fielmente |
| 6. Gate SDD | `python3 scripts/ci/sdd-gate.py` | sdd-gate PASS (0 errors, 40 warnings) — `[EV]` do orquestrador, rerun pós-escrita em 2026-12-09 no worktree `bf08-closure`, base `d39a6d8` | PASS | terminal `[EV]` do orquestrador, transcrito fielmente |
| 7. Cenário de verificação documental | `./scripts/verify-scenario.sh --check-docs` | `verify-scenario.sh --check-docs` exit 0; `check-protected-paths` exit 0 — `[EV]` do orquestrador, rerun pós-escrita em 2026-12-09 no worktree `bf08-closure`, base `d39a6d8` | PASS | terminal `[EV]` do orquestrador, transcrito fielmente |
| 8. Higiene da working tree | `git status --short` | status clean except preserved `.omp/` in main checkout and cycle files in worktree pre-commit (STATE modificado + arquivos novos bug/validação) — `[EV]` do orquestrador, rerun pós-escrita em 2026-12-09 no worktree `bf08-closure`, base `d39a6d8` | PASS | terminal `[EV]` do orquestrador, transcrito fielmente |

## Resumo

Passos 1–8 observados como PASS somente a partir das evidências `[EV]` fornecidas
pelo orquestrador (2026-12-09), transcritas fielmente: build Release com sucesso,
0 erros e apenas o aviso de TFM do `System.Collections.Immutable` 11.0.0 (sem
S3776, oráculo SonarAnalyzer/`TreatWarningsAsErrors`); testes de invalidação de
cache de visualização `Passed 5/5`; CodeQL run `41269515115` com conclusão
`success`; SonarCloud `Code Analysis` com `[success]` no commit `d39a6d8`; e
existência atual de `save_prepare` (`scripts/lib/save.sh:180`) e
`signals_capture` (`scripts/lib/signals.sh:441`). Os passos 6–8 foram rerodados
pelo orquestrador em 2026-12-09 no worktree `bf08-closure`, base `d39a6d8`, e
observados como PASS: sdd-gate PASS (0 errors, 40 warnings);
`verify-scenario.sh --check-docs` exit 0; `check-protected-paths` exit 0; status
clean except preserved `.omp/` in main checkout and cycle files in worktree
pre-commit.

- [NV]: checks remotos do PR ainda não observados.
- PR #844 mergeado pelo SWE (merge commit `47e43de`, 2026-12-09T03:19:09Z), antes deste arquivo ser commitado no PR #846; substituído pelo PR de promoção #847 para a janela BF-08.
- Bundle `evidence-bundle-run-20261122T040544Z-738e` ausente neste checkout
  (gitignored) — declarado, não usado como prova.
