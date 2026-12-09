# Test Roadmap — cycle-80-20-v5-bf08 (fechamento BF-08)

| Campo | Valor |
|---|---|
| slug | `cycle-80-20-v5-bf08` |
| session_id | `20261209T031723Z-lrv-orchestration-v5` |
| branch | `fix/bf08-bug-closures` |
| base | `origin/dev` em `d39a6d8` |
| data | 2026-12-09 |

## Escopo e IDs

- Fechamento BF-08 (bugs residuais incompletos) por backfill retrospectivo honesto
  (fluxo bug R5: `assessment.md` → `fix.md` → `test.md`), sem alteração de nenhum
  código de produção neste fechamento — apenas documentação de bug e este registro
  de validação. Os fixes já estavam no código na base `d39a6d8`.
- Os 7 bugs do escopo, sob `.specify/bugs/`:
  1. `composting-addwaste-complexity` — `fix.md` + `test.md` (completar tríade)
  2. `composting-607-complexity` — `fix.md` + `test.md` (completar tríade)
  3. `composting-load-complexity` — `fix.md` + `test.md` (completar tríade)
  4. `codeql-code-scanning-failure` — `fix.md` + `test.md` (completar tríade)
  5. `gate3-capture-path` — `fix.md` + `test.md` (completar tríade)
  6. `sonarcloud-quality-gate-failure` — `test.md` (fechar estágio de teste)
  7. `visualization-cache-invalidation-failures` — `assessment.md` retrospectivo
- 2 diretórios vazios removidos localmente por untracked (40 dirs → 38 com
  artefatos), registrados no diagnóstico do ciclo em `.specify/memory/STATE.md`.
- Sem FR novo: correção/regularização do registro de bugs; o comportamento
  observável é o registro íntegro (tríades completas) mais as provas abaixo.

## Pré-condições

- Worktree: `.specify/queue/worktrees/bf08-closure`, branch
  `fix/bf08-bug-closures`, base `origin/dev` em `d39a6d8`.
- `GamePath=/home/luis/stardew-assemblies` disponível para restore/build/test
  contra os assemblies do jogo.
- Superfície de verificação exclusivamente headless/CLI (ver justificativa abaixo).
- `.omp/` preservado e fora do escopo: não tocar, não remover, não incorporar.
- Bundle `evidence-bundle-run-20261122T040544Z-738e` **não** está presente neste
  checkout (gitignored): sua ausência é declarada na evidência e ele não é usado
  como prova.

## Superfície headless — justificativa

Este projeto é um mod SMAPI, sem UI de produto própria executável neste ciclo: a
lógica verificável (documentação de bug, build com analyzers, testes de serviço,
checks remotos de CI e existência de funções de script) é exercida por comandos
determinísticos de terminal. Portanto, as sondas CLI abaixo cumprem o papel do
equivalente headless previsto no prompt 0.3 e dispensam capturas de
browser (`browser-use`/`computer-use`): cada passo tem comando exato, resultado
esperado binário (PASS/FAIL) e saída de terminal reproduzível, sem depender de
estado gráfico, de save de jogo ou de interação manual.

## Passos

1. **Build Release com SonarAnalyzer (oráculo S3776)**
   - Comando: `GamePath=/home/luis/stardew-assemblies dotnet build LivingRoots/LivingRoots.csproj -c Release -m:1`
   - Resultado esperado: `Build succeeded`, 0 `Error(s)`. Com
     `SonarAnalyzer.CSharp` 10.38.0.16364 referenciado no `.csproj` e
     `TreatWarningsAsErrors` em `Directory.Build.props`, uma recaída de S3776
     (complexidade cognitiva) nos métodos de `CompostingBinService` quebraria o
     build — é esse o oráculo para os três bugs `composting-*-complexity`. O
     único aviso admissível é a nota de TFM targets do
     `System.Collections.Immutable` 11.0.0.
   - Automatizável? sim

2. **Testes dirigidos de invalidação de cache de visualização**
   - Comando: `GamePath=/home/luis/stardew-assemblies dotnet test LivingRoots.Tests/LivingRoots.Tests.csproj -c Release --filter FullyQualifiedName~VisualizationCacheInvalidationInvariantsTests`
   - Resultado esperado: `Passed 5/5` (`Failed 0`) — prova do bug
     `visualization-cache-invalidation-failures`.
   - Automatizável? sim

3. **CodeQL pós-correção (run de CI)**
   - Comando: `gh run view 41269515115`
   - Resultado esperado: conclusão `success` do run do job CodeQL — prova do bug
     `codeql-code-scanning-failure`.
   - Automatizável? sim (consulta remota somente-leitura)

4. **SonarCloud no commit-base**
   - Comando: `gh api repos/lfgranja/stardew-raizes-vivas/commits/d39a6d8/check-runs --jq '.check_runs[] | select(.name == "SonarCloud Code Analysis") | .conclusion'`
   - Resultado esperado: `[success]` para o check `SonarCloud Code Analysis` no
     commit `d39a6d8` — prova do bug `sonarcloud-quality-gate-failure`.
   - Automatizável? sim (consulta remota somente-leitura)

5. **Existência das funções Gate 3 registradas como ausentes**
   - Comando: `grep -nE '^(save_prepare|signals_capture)\(\)' scripts/lib/save.sh scripts/lib/signals.sh`
   - Resultado esperado: hits `save_prepare` em `scripts/lib/save.sh:180` e
     `signals_capture` em `scripts/lib/signals.sh:441` — existência atual das
     funções que o `assessment.md` de `gate3-capture-path` registrava como não
     implementadas (demais funções Gate 3 conforme linhas de scout em
     `.specify/bugs/gate3-capture-path/`).
   - Automatizável? sim

6. **Gate SDD**
   - Comando: `python3 scripts/ci/sdd-gate.py`
   - Resultado esperado: PASS com 0 errors.
   - Automatizável? sim

7. **Cenário de verificação documental**
   - Comando: `./scripts/verify-scenario.sh --check-docs`
   - Resultado esperado: exit 0.
   - Automatizável? sim

8. **Higiene da working tree**
   - Comando: `git status --short`
   - Resultado esperado: working tree limpa, exceto o preservado fora do escopo
     (`.omp/`) e os artefatos docs-only deste ciclo sob revisão.
   - Automatizável? sim

## Rollback

- Fechar o PR sem merge: nenhum código de produção é tocado neste ciclo — apenas
  documentação de bug e este registro de validação —, logo `dev` permanece intacto.
- Se o merge já tiver ocorrido, reverter o commit de merge restaura exatamente o
  estado anterior, sem efeitos colaterais em código.

## Plano de evidência

A evidência é registrada em `.specify/validations/cycle-80-20-v5-bf08/evidence.md`
(mesmo slug), somente a partir das saídas `[EV]` fornecidas pelo orquestrador
(2026-12-09), transcritas fielmente — nenhuma saída inventada:

| Passo | Comando | Saída | Veredito | Captura |
|---|---|---|---|---|
| 1 | `GamePath=/home/luis/stardew-assemblies dotnet build LivingRoots/LivingRoots.csproj -c Release -m:1` | a registrar em `evidence.md` | PASS/FAIL | terminal em `evidence.md` |
| 2 | `GamePath=/home/luis/stardew-assemblies dotnet test LivingRoots.Tests/LivingRoots.Tests.csproj -c Release --filter FullyQualifiedName~VisualizationCacheInvalidationInvariantsTests` | a registrar em `evidence.md` | PASS/FAIL | terminal em `evidence.md` |
| 3 | `gh run view 41269515115` | a registrar em `evidence.md` | PASS/FAIL | terminal em `evidence.md` |
| 4 | `gh api repos/lfgranja/stardew-raizes-vivas/commits/d39a6d8/check-runs --jq '.check_runs[] \| select(.name == "SonarCloud Code Analysis") \| .conclusion'` | a registrar em `evidence.md` | PASS/FAIL | terminal em `evidence.md` |
| 5 | `grep -nE '^(save_prepare\|signals_capture)\(\)' scripts/lib/save.sh scripts/lib/signals.sh` | a registrar em `evidence.md` | PASS/FAIL | terminal em `evidence.md` |
| 6 | `python3 scripts/ci/sdd-gate.py` | a registrar em `evidence.md` | PASS/FAIL | terminal em `evidence.md` |
| 7 | `./scripts/verify-scenario.sh --check-docs` | a registrar em `evidence.md` | PASS/FAIL | terminal em `evidence.md` |
| 8 | `git status --short` | a registrar em `evidence.md` | PASS/FAIL | terminal em `evidence.md` |
