# Evidence — PR consolidado Dependabot (#861/#863/#862/#865/#858 + pin)

PR: https://github.com/lfgranja/stardew-raizes-vivas/pull/866
Roadmap: `.specify/validations/cycle-80-20-v5-1-deps-consolidado/test-roadmap.md`
Base: `dev@a2607af` (pós-#864). Cherry-picks: `cd22b07` (#861), `b9a82c5` (#863),
`c421d42` (#862), `a5c7630` (#865), `0f21c28` (#858); fixes `d839701` (pin+AGENTS),
`92ef105` (lock Tests). This evidence commit is docs-only on top; checks
re-observed at the new exact head before merge.

Pre-fix state `[EV]` (2026-12-11): #859/#861 red at Quality Gate/static with
`assert '11.0.101' == '11.0.100'` (`test_analyzer_config.py:88`); all other
dependabot PRs red at restore with NU1903 (STJ 11.0.0 na base — removido pelo
#864 antes deste PR).

| Passo | Comando/ação | Saída observada | Resultado | Captura/ref |
|---|---|---|---|---|
| 1 pin contract local | `pytest scripts/quality-gate/tests/test_analyzer_config.py -q` (2026-12-11) | `35 passed` | PASS | terminal |
| 2 suite quality-gate local | `pytest scripts/quality-gate/tests -q` | `180 passed in 16.59s` | PASS | terminal |
| 3 restore locked local | `dotnet restore --locked-mode -m:1` | inicial: NU1004 no Tests (transitivo Immutable stale) → lock regenerado `--force-evaluate` (diff 8 linhas, só Immutable 11.0.1), commit `92ef105`; re-run: 4 projetos restaurados, limpo | PASS | terminal |
| 4 required exato `92ef105` | `gh pr checks 866 --watch` RC=0 | `Build and Test pass` 59s, `sdd-gate pass` | PASS | https://github.com/lfgranja/stardew-raizes-vivas/actions/runs/48765410378/job/149915733864 |
| 5 Quality Gate + verify exatos | idem | `static/sca/build-analysis/gate pass`, `verify pass` (upload-artifact@v7 exercitado) | PASS | https://github.com/lfgranja/stardew-raizes-vivas/actions/runs/48765410200/job/149915734404 |
| 6 higiene diff | `git diff --stat origin/dev...HEAD` em `92ef105` | 10 arquivos: 3 csproj, 3 locks, verify-scenario.yml (1 linha), test_analyzer_config.py (1 linha), AGENTS.md, roadmap | PASS | terminal |
| 7 ACR independente | revisor contexto limpo | NO BLOCKERS; 2 P3: roadmap fora da enumeração do corpo (listado aqui/evidence) e subject do cherry-pick #858 truncado (cosmético, corpo preservado) — ambos aceitos sem correção por custo/benefício | PASS | comentário ACR no PR #866 |

## Resumo
Pós-bumps: todos os checks verdes no head `92ef105` + reobservação no head
docs-only antes do merge. #859/#860 subsumidos por #861/#863 (fechados com
ponteiro após o merge). Nenhum merge em `main`, nenhum deploy.
