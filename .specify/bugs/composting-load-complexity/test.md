# Bug Verification: SonarCloud S3776 — complexidade de `LoadData`

- **Slug**: composting-load-complexity
- **Tested**: 2026-12-09 (saídas [EV] fornecidas pelo orquestrador, transcritas fielmente)
- **Assessment**: ./assessment.md
- **Fix**: ./fix.md
- **Result**: verified

## Summary

O defeito está fechado no código atual: `LoadData` (`CompostingBinService.cs:460-516`) foi
achatado e delega a `LoadBinsForLocation` (`:573-592`), `TryLoadBinRecord` (`:594-627`) e
`IsWorldStateContradicting` (`:629-642`), com o cache montado fora do lock e trocado sob lock
curto. A prova é o oráculo de build: `SonarAnalyzer.CSharp 10.38.0.16364`
(`LivingRoots.csproj:20`) com `TreatWarningsAsErrors` (`Directory.Build.props:5`) compila sem
erro S3776 — um S3776 reincidente quebraria o build.

## Checks Performed

| Check | Command / Action | Result | Notes |
|---|---|---|---|
| Oráculo de build (S3776) | `GamePath=/home/luis/stardew-assemblies dotnet build LivingRoots/LivingRoots.csproj -c Release -m:1` | **pass** | `Build succeeded, 0 Error(s)`; único warning é a nota de TFM do `System.Collections.Immutable 11.0.0`, **não** um S3776 |
| Corroboração SonarCloud | check-run `SonarCloud Code Analysis` no commit `d39a6d8` via `gh api` | **pass** | `[success]` (transcrição [EV] do orquestrador) |
| Estrutura atual | Leitura de `CompostingBinService.cs:460-642` | **pass** | `LoadData` achatado + helpers, conforme `fix.md`; regras T060/T079 preservadas em `TryLoadBinRecord` |
| Código de produção alterado por este fechamento | — | **n/a** | Nenhum; apenas `fix.md`/`test.md` |

## Output Excerpts ([EV] do orquestrador, 2026-12-09)

```
$ GamePath=/home/luis/stardew-assemblies dotnet build LivingRoots/LivingRoots.csproj -c Release -m:1
Build succeeded.
    1 Warning(s)   (System.Collections.Immutable 11.0.0 — nota de TFM, não S3776)
    0 Error(s)
```

## Residual Risks

- **[NV] Números cognitivos exatos não recomputados.** Não foi medida a complexidade numérica
  de `LoadData`/helpers. O oráculo de build (SonarAnalyzer + `TreatWarningsAsErrors`, portanto
  S3776 vira erro) substitui essa medição.
- **Evidência de bundle ausente neste checkout.** O bundle
  `evidence-bundle-run-20261122T040544Z-738e` **não está presente** nesta árvore (gitignored);
  não é usado como evidência aqui. As saídas acima vêm do orquestrador.
- **Verificação retrospectiva.** As linhas citadas são as do código atual em `d39a6d8`; o
  `LoadData` pré-refatoração (complexidade 32) não foi reexecutado. Equivalência comportamental
  fina (T056/T060/T079) não foi re-testada neste fechamento — nenhum código mudou.

## Recommendation

**Close the bug — verified.** A extração de helpers está no código atual e o oráculo S3776
(build Release verde, único warning alheio à regra) confirma o fechamento.
