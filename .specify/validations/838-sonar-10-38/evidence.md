# Evidence — PR #838 SonarAnalyzer 10.38.0.16364

PR: https://github.com/lfgranja/stardew-raizes-vivas/pull/838
Roadmap: `.specify/validations/838-sonar-10-38/test-roadmap.md`
Base: `dev@c5260be`. Code head observed green: `0d49a2fe242698adaa30759ca8844c2f1866195f` (bump `77edd02` + pin-fix `0d49a2f`). This evidence commit is docs-only on top; checks re-observed at the new head before merge (0.0.4).

| Passo | Comando/ação | Saída observada | Resultado | Captura/ref |
|---|---|---|---|---|
| 1 pin test local | `python3 -m pytest scripts/quality-gate/tests/test_analyzer_config.py -q` (worktree pr838-sonar, 2026-12-08) | `35 passed in 0.34s` | PASS | terminal session |
| 2 restore local/locked remoto | `Quality Gate / build-analysis` run 48200561637 job 147951507861 | `dotnet restore --locked-mode` + build-analysis pass | PASS | https://github.com/lfgranja/stardew-raizes-vivas/actions/runs/48200561637/job/147951507861 |
| 3 sdd-gate exato | `gh pr checks 838 --watch` RC=0 em `0d49a2f` | `sdd-gate pass` 4s | PASS | https://github.com/lfgranja/stardew-raizes-vivas/actions/runs/48200561364/job/147951506784 |
| 4 Build and Test | idem | `Build and Test pass` 1m30s (restore/build/test reais, sem BUILDDEPS ausente) | PASS | https://github.com/lfgranja/stardew-raizes-vivas/actions/runs/48200561458/job/147951507015 |
| 6 Quality Gate/static | idem | `Quality Gate / static pass` 48s; antes do fix: `AssertionError: assert '10.38.0.16364' == '10.37.0.15768'` (run 47255400973) | PASS | https://github.com/lfgranja/stardew-raizes-vivas/actions/runs/48200561637/job/147951507692 |
| 7 higiene diff | `git diff --stat c5260be...HEAD` (revisor) | 8 arquivos previstos, nenhum fora de escopo; grep `10.37.0.15768` em código vivo = vazio | PASS | ACR abaixo |

## Agentic Code Review (0.4)
- Autor da correção do pin: `Fix838Pin`; revisor independente (contexto limpo, provider distinto): `Review838`.
- Veredito: **NO BLOCKERS**. Findings: 2×P3 (roadmap atribuía locked-mode ao Build and Test e passo de higiene inexequível) — **ambos corrigidos** neste commit (novo passo 5 build-analysis; passo 7 com `c5260be...HEAD`).
- Achado descartado pelo revisor com evidência: `contentHash` ≠ SHA512 do catálogo — desvio pré-existente em 10.36/10.37, sem impacto (locked-mode verde).

## Resumo
Pré-fix `77edd02`: required verdes, `Quality Gate / static`+`gate` vermelhos pelo pin. Pós-fix `0d49a2f`: 10 pass / 0 fail / 2 skipping (codeql, Semgrep) em `gh pr checks --watch` RC=0. Nenhum merge em `main`, nenhum deploy.
