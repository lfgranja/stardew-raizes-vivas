# Evidência — cycle-80-20-reconciliation

| Campo | Valor |
|---|---|
| slug | `cycle-80-20-reconciliation` |
| session_id | `20261209T023216Z-lrv-orchestration-80-20` |
| branch | `docs/cycle-80-20-reconciliation` |
| base | `e0c2a51` |
| data | 2026-12-09 |

## Superfície headless — justificativa

Este projeto é um mod SMAPI, sem UI de produto própria executável neste ciclo: a lógica verificável é exercida por sondas determinísticas de terminal (CLI). Portanto `browser-use` foi dispensado: cada passo tem comando exato, saída de terminal observada e veredito binário PASS/FAIL, sem depender de estado gráfico, de save de jogo ou de interação manual em navegador.


## Passos

| Passo | Comando/Acao | Saida observada | PASS/FAIL | Referencia |
|---|---|---|---|---|
| 1. Gate SDD | `python3 scripts/ci/sdd-gate.py` | PASS (0 errors, 41 warnings) — rerun final observado em 2026-12-09, após todos os arquivos incorporados | PASS | `test-roadmap.md` passo 1 |
| 2. Cenário de verificação documental | `./scripts/verify-scenario.sh --check-docs` | exit 0 — rerun final observado em 2026-12-09, após todos os arquivos incorporados | PASS | `test-roadmap.md` passo 2 |
| 3. Caminhos protegidos | `./scripts/check-protected-paths.sh` | exit 0 (nenhum caminho protegido alterado) — rerun final observado em 2026-12-09, após todos os arquivos incorporados | PASS | `test-roadmap.md` passo 3 |
| 4. Ausência do símbolo morto em produção | `grep -rn --include='*.cs' 'harvested' LivingRoots/` | Único hit: `LivingRoots/Services/HarvestInventoryDelta.cs:14`, em prose de doc-comment; nenhum símbolo de produção | PASS | `test-roadmap.md` passo 4 |
| 5. Build Release com SonarAnalyzer (oráculo S2583) | `GamePath=/home/luis/stardew-assemblies dotnet build LivingRoots/LivingRoots.csproj -c Release -m:1` | Build succeeded, 1 Warning(s), 0 Error(s), 20.88s. O único aviso é o de TFM targets do `System.Collections.Immutable` 11.0.0, não o S2583; com SonarAnalyzer.CSharp 10.38.0.16364 e `TreatWarningsAsErrors`, uma recaída de S2583 quebraria o build | PASS | `test-roadmap.md` passo 5; bug `compostingbin-s2583-unreachable` |
| 6. Testes do serviço afetado | `GamePath=/home/luis/stardew-assemblies dotnet test LivingRoots.Tests/LivingRoots.Tests.csproj -c Release --filter FullyQualifiedName~CompostingBinServiceTests` | Primeiríssima tentativa com `--no-restore` falhou com NETSDK1005 (assets `net6.0` stale), registrada como nota, não como falha do produto. Após `dotnet restore --locked-mode` (exit 0): Passed 43, Failed 0, Skipped 0, Total 43 | PASS | `test-roadmap.md` passo 6 |
| 7. Higiene da working tree | `git status --short` | working tree limpa, exceto preservados fora do escopo (`.omp/` untracked, `stash@{0}` intacto) — observado em 2026-12-09, após todos os arquivos incorporados | PASS | `test-roadmap.md` passo 7 |

## Resumo

Todos os 7 passos do `test-roadmap.md` foram observados como PASS a partir da evidência executada pelo orquestrador, sem saídas inventadas. Os reruns finais executados após todos os arquivos incorporados foram observados (2026-12-09): gate SDD PASS (0 errors, 41 warnings), `verify-scenario.sh --check-docs` exit 0, `check-protected-paths.sh` exit 0 e `git status --short` limpo exceto `.omp/` untracked preservado. Os demais passos foram observados na execução registrada: `grep` de `harvested` restrito a doc-comment, build Release com 0 erros em 20.88s (aviso único do `System.Collections.Immutable`, não S2583), restore `--locked-mode` com exit 0 seguido de 43/43 testes aprovados (NETSDK1005 da primeira tentativa com assets stale registrado como nota).

- [NV]: checks remotos do PR ainda não observados.
- [NV]: promoção para `main` fora de escopo (escalação SWE).
