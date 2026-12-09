# Test Roadmap — cycle-80-20-reconciliation

| Campo | Valor |
|---|---|
| slug | `cycle-80-20-reconciliation` |
| session_id | `20261209T023216Z-lrv-orchestration-80-20` |
| branch | `docs/cycle-80-20-reconciliation` |
| base | `origin/dev` em `e0c2a51` |
| data | 2026-12-09 |

## Escopo e IDs

- (a) Consolidação dos documentos herdados `AGENTS.md`, `ROADMAP.md`, `OBJETIVO.md` e `STATE.md`: reconciliação do estado documental acumulado em sessões anteriores, sem alteração de comportamento de produção.
- (b) Fechamento do estágio `bug.test` do bug `compostingbin-s2583-unreachable`: verificação independente da correção do aviso Sonar S2583 (condição sempre falsa) em `CompostingBinService.CollectCompost`.
- IDs do bug: `.specify/bugs/compostingbin-s2583-unreachable/assessment.md` e `.specify/bugs/compostingbin-s2583-unreachable/fix.md`.
- Sem FR novo: trata-se de ciclo de reconciliação/herança; a definição de pronto (DoD) aplicável é a registrada no topo de `STATE.md`.

## Pré-condições

- `GamePath=/home/luis/stardew-assemblies` disponível para restore/build contra os assemblies do jogo.
- Checkout na branch `docs/cycle-80-20-reconciliation`, a partir de `origin/dev` em `e0c2a51`.
- Superfície de verificação exclusivamente headless/CLI (ver justificativa abaixo).
- `.omp/` e `stash@{0}` preservados e fora do escopo: não devem ser tocados, removidos nem incorporados pelo PR.

## Superfície headless — justificativa

Este projeto é um mod SMAPI, sem UI de produto própria executável neste ciclo: a lógica verificável (documentação, gate SDD, ausência do símbolo morto, build com analyzers e testes de serviço) é exercida por comandos determinísticos de terminal. Portanto, as sondas CLI abaixo cumprem o papel do equivalente headless previsto no prompt 0.3 e dispensam capturas de browser (`browser-use`/`computer-use`): cada passo tem comando exato, resultado esperado binário (PASS/FAIL) e saída de terminal reproduzível, sem depender de estado gráfico, de save de jogo ou de interação manual.

## Passos

1. **Gate SDD**
   - Comando: `python3 scripts/ci/sdd-gate.py`
   - Resultado esperado: PASS com 0 errors.
   - Automatizável? sim

2. **Cenário de verificação documental**
   - Comando: `./scripts/verify-scenario.sh --check-docs`
   - Resultado esperado: exit 0.
   - Automatizável? sim

3. **Caminhos protegidos**
   - Comando: `./scripts/check-protected-paths.sh`
   - Resultado esperado: pass (nenhum caminho protegido alterado).
   - Automatizável? sim

4. **Ausência do símbolo morto em produção**
   - Comando: `grep -rn --include='*.cs' 'harvested' LivingRoots/`
   - Resultado esperado: nenhum símbolo/campo `harvested` no código de produção; ocorrência em prosa de doc-comment (`LivingRoots/Services/HarvestInventoryDelta.cs:14`) é aceitável e registrada em evidência.
   - Automatizável? sim

5. **Build Release com SonarAnalyzer (oráculo S2583)**
   - Comando: `GamePath=/home/luis/stardew-assemblies dotnet build LivingRoots/LivingRoots.csproj -c Release -m:1`
   - Resultado esperado: 0 errors. Com SonarAnalyzer ativo e `TreatWarningsAsErrors`, uma recaída do S2583 em `CompostingBinService.CollectCompost` quebraria o build.
   - Automatizável? sim

6. **Testes do serviço afetado**
   - Comando: `GamePath=/home/luis/stardew-assemblies dotnet test LivingRoots.Tests/LivingRoots.Tests.csproj -c Release --filter FullyQualifiedName~CompostingBinServiceTests`
   - Resultado esperado: todos os testes de `CompostingBinServiceTests` passam.
   - Automatizável? sim

7. **Higiene da working tree**
   - Comando: `git status --short`
   - Resultado esperado: working tree limpa, exceto os preservados fora do escopo (`.omp/` e o `stash@{0}` intacto, que não aparece como alteração).
   - Automatizável? sim

## Rollback

- Fechar o PR sem merge: nenhum código de produção é tocado neste ciclo — apenas documentos e o `test.md` do bug —, logo `dev` permanece intacto.
- Se o merge já tiver ocorrido, reverter o commit de merge (`git revert` do merge) restaura exatamente o estado anterior, sem efeitos colaterais em código.

## Plano de evidência

A evidência será registrada pelo orquestrador após a execução, em `.specify/validations/cycle-80-20-reconciliation/evidence.md` (mesmo slug), a partir das capturas de terminal de cada passo:

| Passo | Comando | Saída | Veredito | Captura |
|---|---|---|---|---|
| 1 | `python3 scripts/ci/sdd-gate.py` | a registrar | PASS/FAIL | terminal em `evidence.md` |
| 2 | `./scripts/verify-scenario.sh --check-docs` | a registrar | PASS/FAIL | terminal em `evidence.md` |
| 3 | `./scripts/check-protected-paths.sh` | a registrar | PASS/FAIL | terminal em `evidence.md` |
| 4 | `grep -rn --include='*.cs' 'harvested' LivingRoots/` | a registrar | PASS/FAIL | terminal em `evidence.md` |
| 5 | `GamePath=/home/luis/stardew-assemblies dotnet build LivingRoots/LivingRoots.csproj -c Release -m:1` | a registrar | PASS/FAIL | terminal em `evidence.md` |
| 6 | `GamePath=/home/luis/stardew-assemblies dotnet test LivingRoots.Tests/LivingRoots.Tests.csproj -c Release --filter FullyQualifiedName~CompostingBinServiceTests` | a registrar | PASS/FAIL | terminal em `evidence.md` |
| 7 | `git status --short` | a registrar | PASS/FAIL | terminal em `evidence.md` |
