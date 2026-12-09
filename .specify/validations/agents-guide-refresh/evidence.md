# Evidence — PR #842 AGENTS.md guide refresh

PR: https://github.com/lfgranja/stardew-raizes-vivas/pull/842
Roadmap: `.specify/validations/agents-guide-refresh/test-roadmap.md`
Base: `dev@e768a4f`. Code head observed green: `dc27b27ba367f918d8f054c2bd5b56db960a5af5`. This evidence commit is docs-only on top; checks re-observed at the new head before merge.

| Passo | Comando/ação | Saída observada (2026-12-08) | Resultado |
|---|---|---|---|
| 1 diffstat | `git diff --stat` na worktree | `AGENTS.md 159 changed, 73 insertions(+), 86 deletions(-)` (1 arquivo) | PASS |
| 2 higiene | `git diff --check` | limpo (`DIFF_CHECK_OK`) | PASS |
| 2 claims | grep de âncoras no texto final | bandas `[0,31) [31,71) [71,100]` e `NaN≠0` presentes; `GamePath=/home/luis/stardew-assemblies` nos comandos | PASS |
| 4 remoto | `gh pr checks 842 --watch` RC=0 em `dc27b27` | `Build and Test pass` 55s, `sdd-gate pass` 7s, 0 fail no rollup | PASS |

## Agentic Code Review (0.4)
Revisor independente `Review842` (contexto limpo): **NO BLOCKERS**, 4×P2 + 2×P3 factuais. Corrigidos neste commit: cabeçalho obsoleto do `DomainLayeringTests` (grep `using Stardew` em Domain = 0, teste verde), escopo de `STARDEW_GAME_PATH` (só scripts; `dotnet` usa a propriedade `GamePath`), pino SonarAnalyzer → `10.38.0.16364`, wording append-only → append/update, passo 1 do roadmap. **Não corrigido (revisor desatualizado):** o achado sobre `BUILDDEPS_TOKEN` não ser segredo de Dependabot — `[EV]` 2026-12-08 `gh api repos/lfgranja/stardew-raizes-vivas/dependabot/secrets` lista `BUILDDEPS_TOKEN` (criado 2026-11-27, ledger da sessão de desbloqueio), e os PRs Dependabot #828–#838 rodaram `Build and Test` completo; o registro no registry é anterior à provisão. Comentário completo no PR #842.

## Resumo
Mudança só-documental com checks verdes no head exato. Nenhum merge em `main`, nenhum deploy.
