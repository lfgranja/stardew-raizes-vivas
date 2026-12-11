# Evidence — fix flaky T126/PoorFloorAt1 (health 0.0f)

Roadmap: `.specify/validations/cycle-80-20-v5-1-t126-zero/test-roadmap.md`
Base: `dev@a2607af`. Local runs executed 2026-12-11 in worktree `t126-fix`.
This evidence commit is docs-only on top of the fix; remote checks
re-observed at the exact head before merge.

| Passo | Comando/ação | Saída observada | Resultado | Captura/ref |
|---|---|---|---|---|
| reproducao pre-fix (CI) | runs 48295536748 (#857) e 48765680230 (#866 build-analysis) | ambas: Falsifiable, Original `0.0f`, `Assert.Contains` em coleção vazia no helper | bug provado | https://github.com/lfgranja/stardew-raizes-vivas/actions/runs/48765680230/job/149916665649 |
| reproducao pre-fix (local) | 12 runs filtradas `--no-build` nas 2 propriedades (checkout principal, codigo dev) | 12/12 Aprovado (0.0f não gerado) | não reproduzido local | terminal |
| 1 build Release | `dotnet build LivingRoots.Tests -c Release -m:1` | 0 erros; warnings pré-existentes (Immutable net6, Mono.Cecil MSB3277), nenhum do codigo novo | PASS | terminal |
| 2 targeted x3 | filtro T126+PoorFloorAt1+T126_ZeroHealth | 3/3 Aprovado em cada uma das 3 execuções | PASS | terminal |
| 3 classe completa | filtro `SoilHealthVisualizationTests` | 19/19 Aprovado (inclui o Fact novo) | PASS | terminal |
| 4 format | `dotnet format --verify-no-changes --include SoilHealthVisualizationTests.cs` | RC=0 | PASS | terminal |
| 5 remoto head exato | `gh pr checks 867 --watch` RC=0 em `e275c0f`; apos P3s novo head reobservado antes do merge | Build and Test pass, Quality Gate gate pass (build-analysis incluso) | PASS | https://github.com/lfgranja/stardew-raizes-vivas/actions/runs/48767382162/job/149923163294 |
| 6 ACR | revisor contexto limpo (round 1) | NO BLOCKERS; 2 P3 corrigidos: precisao do comentario (mulch branch) + controle positivo no Fact deterministico | PASS | comentario ACR no PR #867 |

Preserved (declarado): comportamento de produção inalterado — nenhum arquivo
de produção tocado; caminhos não-zero/não-finitos das asserções inalterados.
