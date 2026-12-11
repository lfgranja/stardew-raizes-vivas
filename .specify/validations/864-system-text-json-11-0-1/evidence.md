# Evidence — PR #864 System.Text.Json 11.0.1

PR: https://github.com/lfgranja/stardew-raizes-vivas/pull/864
Roadmap: `.specify/validations/864-system-text-json-11-0-1/test-roadmap.md`
Base: `dev@3b6b921`. Bump head: `75e7a26c201e19874372b7cc38282199ec006d26`.
This evidence commit is docs-only on top of the bump; checks re-observed at
the new exact head before merge (see ACR note and final `gh pr checks`).

Pre-fix state `[EV]` (2026-12-11): every other open PR on `dev` fails restore
with `NU1903: Package 'System.Text.Json' 11.0.0 has a known high severity
vulnerability` (GHSA-jhxf-6qff-p2jg / CVE-2026-128145); Quality Gate sca
reports the CVE against `LivingRoots.Tests/packages.lock.json`.

| Passo | Comando/ação | Saída observada | Resultado | Captura/ref |
|---|---|---|---|---|
| 1 restore locked local | `GamePath=/home/luis/stardew-assemblies dotnet restore --locked-mode -m:1` (worktree pr864-stj, 2026-12-11) | 4 projetos restaurados, RC=0; grep NU1903 em restore normal = 0 ocorrências | PASS | terminal session |
| 2 pin suite local | `PYTHONPATH=scripts/quality-gate python3 -m pytest scripts/quality-gate/tests/test_analyzer_config.py -q` | `35 passed in 0.49s` | PASS | terminal session |
| 3 required exato `75e7a26` | `gh pr checks 864` | `Build and Test pass` (run 48702059760), `sdd-gate pass` | PASS | https://github.com/lfgranja/stardew-raizes-vivas/actions/runs/48702059760/job/149703840163 |
| 4 Quality Gate exato | `gh pr checks 864` | `static/sca/build-analysis/gate pass`; sca sem CVE-2026-128145 | PASS | https://github.com/lfgranja/stardew-raizes-vivas/actions/runs/48702059612/job/149704554881 |
| 5 higiene diff | `git diff --stat origin/dev...HEAD` | exatamente 2 arquivos (csproj + lock), 10+/10− | PASS | terminal session |
| 6 ACR independente | revisor contexto limpo, sem autoavaliação do autor | NO BLOCKERS; 1 P3 advisory: `AGENTS.md:131` lista STJ 11.0.0 (inventário stale) — correção incluída no PR consolidado de follow-up, sem impacto de restore | PASS | comentário ACR no PR #864 |

## Resumo
Pós-bump `75e7a26`: todos os checks verdes (`gh pr checks` RC=0, mergeState
CLEAN). Nenhum merge em `main`, nenhum deploy.
