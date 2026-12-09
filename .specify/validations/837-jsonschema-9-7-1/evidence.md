# Evidence — PR #837 JsonSchema.Net 9.7.1

PR: https://github.com/lfgranja/stardew-raizes-vivas/pull/837
Roadmap: `.specify/validations/837-jsonschema-9-7-1/test-roadmap.md`
Base: `dev@c5260be`. Code head observed green: `a9fbbfdcc4e2f252fe8ea289cbf07fc06bf964a7` (bump `825eab4` + lock-fix `a9fbbfd`). This evidence commit is docs-only on top; checks re-observed at the new head before merge (0.0.4).

| Passo | Comando/ação | Saída observada | Resultado | Captura/ref |
|---|---|---|---|---|
| lock regen | `GamePath=/home/luis/stardew-assemblies dotnet restore LivingRoots.Tests/LivingRoots.Tests.csproj --force-evaluate` (2026-12-08) | exit 0, 4 projetos restaurados; diff = 3 linhas JsonSchema.Net (`[9.7.0, )`→`[9.7.1, )`, resolved 9.7.0→9.7.1, contentHash) | PASS | terminal; revisor confirmou zero drift lateral |
| locked-mode local | `dotnet restore LivingRoots.Tests/LivingRoots.Tests.csproj --locked-mode` | Restored ×4, sem NU1004 | PASS | terminal session |
| required exatos | `gh pr checks 837 --watch` RC=0 em `a9fbbfd` | `sdd-gate pass`, `Build and Test pass` 1m26s | PASS | https://github.com/lfgranja/stardew-raizes-vivas/actions/runs/48200564587/job/147951516758 |
| build-analysis/formatting/verify | idem | `Quality Gate / build-analysis pass`, `Check Formatting pass`, `verify pass` (antes: NU1004 `packages lock file is inconsistent` no run 47255239954) | PASS | https://github.com/lfgranja/stardew-raizes-vivas/actions/runs/48200564549/job/147951517213 |

## Agentic Code Review (0.4)
- Autor da regeneração do lock: `Fix837Lock`; revisor independente (contexto limpo): `Review837`.
- Veredito: **NO BLOCKERS**, 0 findings (P1/P2/P3 = 0/0/0). Confirmou: diff mínimo do lock, Runner sem lock próprio é consistente com o histórico, `contentHash` gravado pelo NuGet confere com o feed.

## Resumo
Pré-fix `825eab4`: required verdes, `build-analysis`/`Check Formatting`/`verify` vermelhos por NU1004. Pós-fix `a9fbbfd`: 10 pass / 0 fail / 2 skipping em `gh pr checks --watch` RC=0. Nenhum merge em `main`, nenhum deploy.
