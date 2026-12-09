# Bug Verification: SonarCloud Quality Gate failure

- **Slug**: sonarcloud-quality-gate-failure
- **Tested**: 2026-12-09 (closure BF-08; evidência `[EV]` fornecida pelo orquestrador, transcrita fielmente)
- **Assessment**: ./assessment.md
- **Fix**: ./fix.md
- **Result**: verified with scope

## Summary

**Verified with scope (verificado com escopo delimitado).** O sintoma original — Quality Gate do
SonarCloud reprovando em Security/Reliability no new code (assessment, 2026-11-01) — não se
reproduz mais como gate bloqueante no `dev` HEAD `d39a6d8`: o check externo do SonarCloud está
`[success]` nesse commit (evidência `[EV]` 4 do contrato).

Isso **não** significa que o `fix.md` original foi aplicado. Ele permanece, honestamente, o que
sempre foi:

> `fix.md:6` — `**Status**: partial`
>
> `fix.md:10` — "No automated code change was applied."
>
> `fix.md:16` — `| (none) | not-applied | See deviations |`
>
> `fix.md:22` — "No source or workflow files were modified."

Os itens `partial`/`not-applied` do `fix.md` original foram **substituídos por trabalho posterior**,
não retroativamente aplicados por este fechamento:

1. **Marcadores `# NOSONAR`** nos comandos de workflow que o SonarCloud sinalizava como hotspots
   de segurança (`npx`/`pip`): `.github/workflows/quality-gate.yml:41` e `:44` (`pip install`),
   `:103` (`npx --yes jscpd@5.4.2 …`) e `:131` (`pip install`, job `sca`). Verificado por leitura
   direta do arquivo neste checkout.
2. **SonarCloud substituído como gate** pelo gate OSS local das specs `011`/`012`
   (`specs/011-local-oss-quality-gate/spec.md` — "Local OSS Quality Gate (replacing SonarCloud
   assessments)"; `specs/012-sonarcloud-to-local-gate-baseline-readiness/spec.md`). O SonarCloud
   foi mantido apenas como check externo, não como gate local bloqueante.
3. **SonarCloud verde no `dev`** em `d39a6d8` via `gh api` (`[EV]` 4): o check `SonarCloud Code
   Analysis` concluiu `[success]`.

Declaração de comportamento preservado: **nenhum código de produção foi alterado por este
fechamento (BF-08)** — apenas documentação de bug.

## Checks Performed

| Check | Command / Action | Result | Notes |
|-------|------------------|--------|-------|
| Build Release + oráculo S3776 local | `GamePath=/home/luis/stardew-assemblies dotnet build LivingRoots/LivingRoots.csproj -c Release -m:1` | pass | `[EV]` 1 (2026-12-09): Build succeeded, 1 Warning(s) (nota de TFM do `System.Collections.Immutable` 11.0.0 apenas), 0 Error(s). `SonarAnalyzer.CSharp` 10.38.0.16364 em `LivingRoots/LivingRoots.csproj:20` + `TreatWarningsAsErrors` em `Directory.Build.props:5` formam o oráculo local da regra S3776 (complexidade cognitiva) |
| Marcadores `# NOSONAR` (pip/npx) | leitura de `.github/workflows/quality-gate.yml` | pass | Linhas `:41`, `:44`, `:103`, `:131` presentes (verificado por leitura neste checkout, não via `[EV]`) |
| Gate local OSS substitui SonarCloud | leitura de `specs/011-local-oss-quality-gate/spec.md` e `specs/012-sonarcloud-to-local-gate-baseline-readiness/spec.md` | pass | Spec 011 titulo-se "replacing SonarCloud assessments"; spec 012 captura baselines pós-zero de issues do SonarCloud para o gate local. SonarCloud mantido como check externo |
| SonarCloud ao vivo no `dev` HEAD | `gh api` check-runs no commit `d39a6d8`, selecionar SonarCloud Code Analysis | pass | `[EV]` 4 (evidência 4 do contrato): `[success]` |
| CodeQL | `gh run view 41269515115` | pass | `[EV]` 3: conclusion `success` |
| Funções Gate 3 citadas | `save_prepare` em `scripts/lib/save.sh:180`; `signals_capture` em `scripts/lib/signals.sh:441` | pass | `[EV]` 5 (grep do orquestrador, reconferido por grep neste checkout: `save_prepare() {` em `:180`, `signals_capture() {` em `:441`). Outras funções: não recitadas aqui |
| Evidence bundle `evidence-bundle-run-20261122T040544Z-738e` | inspeção deste checkout | not-present | **Ausente neste checkout (gitignored)** — declarado honestamente; a evidência do bundle não pôde ser reconferida localmente e nenhum resultado acima depende dela |

## Output Excerpts

Trechos `[EV]` fornecidos pelo orquestrador em 2026-12-09, transcritos fielmente (sem reexecução
neste fechamento):

```
(1) Build: GamePath=/home/luis/stardew-assemblies dotnet build LivingRoots/LivingRoots.csproj -c Release -m:1
    -> Build succeeded, 1 Warning(s) (System.Collections.Immutable 11.0.0 TFM targets note only), 0 Error(s).
    SonarAnalyzer.CSharp 10.38.0.16364 in csproj + TreatWarningsAsErrors in Directory.Build.props = S3776 oracle.

(3) CodeQL: gh run view 41269515115 conclusion success.

(4) SonarCloud: gh api check-runs on commit d39a6d8 select SonarCloud Code Analysis -> [success].

(5) Gate3 functions: save_prepare scripts/lib/save.sh:180, signals_capture scripts/lib/signals.sh:441 (orchestrator grep).
```

Verificação direta por leitura/grep neste checkout (2026-12-09):

```
.github/workflows/quality-gate.yml:41    pip install -r scripts/quality-gate/requirements-ci.txt # NOSONAR
.github/workflows/quality-gate.yml:44    pip install -r scripts/quality-gate/requirements-dev.txt # NOSONAR
.github/workflows/quality-gate.yml:103   npx --yes jscpd@5.4.2 LivingRoots/ … # NOSONAR
.github/workflows/quality-gate.yml:131   pip install -r scripts/quality-gate/requirements-ci.txt # NOSONAR
LivingRoots/LivingRoots.csproj:20        SonarAnalyzer.CSharp Version="10.38.0.16364"
Directory.Build.props:5                  <TreatWarningsAsErrors>true</TreatWarningsAsErrors>
scripts/lib/save.sh:180                  save_prepare() {
scripts/lib/signals.sh:441               signals_capture() {
evidence-bundle-run-20261122T040544Z-738e: NOT PRESENT in this checkout (gitignored)
```

## Residual Risks

- **O `fix.md` original continua `partial`/`not-applied`.** Este `test.md` não o reescreve: a
  superação veio de trabalho posterior (`# NOSONAR`, specs 011/012, SonarCloud verde no `dev`),
  não de uma aplicação tardia e silenciosa da remediação preferida do assessment (triagem na UI
  do SonarCloud + refatoração de complexidade) — essa continua sem registro contemporâneo aqui.
- **Os `# NOSONAR` são supressões intencionais por linha**, não correções dos comandos `pip`/`npx`:
  um futuro leitor vê o marcador, mas a justificativa (versões pinadas, URLs HTTPS) está no
  histórico das specs 011/012, não inline em cada linha.
- **O SonarCloud é hoje apenas check externo.** Se ele voltar a falhar, a regressão aparece lá;
  localmente, quem bloqueia é o gate OSS das specs 011/012 (incl. o oráculo S3776 via
  `SonarAnalyzer.CSharp`), não o Quality Gate C de Security/Reliability do SonarCloud.
- **O evidence bundle `evidence-bundle-run-20261122T040544Z-738e` está ausente neste checkout
  (gitignored).** As funções Gate 3 citadas (`save.sh:180`, `signals.sh:441`) foram confirmadas,
  mas a evidência agregada do bundle não pôde ser reconferida localmente durante este fechamento.

## Recommendation

**Close the bug — verified with scope.** O SonarCloud está verde no `dev` HEAD `d39a6d8`
(`[EV]` 4), o CodeQL da run `41269515115` concluiu com sucesso (`[EV]` 3) e o build Release
passa com 0 erros sob o oráculo local S3776 (`[EV]` 1); os hotspots `pip`/`npx` estão marcados
`# NOSONAR` em `quality-gate.yml:41,44,103,131` e o SonarCloud foi substituído como gate pelo
gate OSS local das specs 011/012. O escopo desta verificação é exatamente esse estado atual —
ele não apaga o `partial`/`not-applied` do `fix.md` de 2026-11-01, que este fechamento cita em
 vez de reescrever. Nenhum código de produção foi alterado pelo BF-08.
