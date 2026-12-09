# Bug Verification: SonarCloud S2583 — condição inalcançável em CollectCompost

- **Slug**: compostingbin-s2583-unreachable
- **Tested**: 2026-12-09
- **Assessment**: ./assessment.md
- **Fix**: ./fix.md
- **Result**: verified

## Summary

O defeito não se reproduz mais. A flag redundante `harvested` e o guarda
`if (harvested)` sempre verdadeiro, apontados pelo SonarCloud (regra
`csharpsquid:S2583`) em `LivingRoots/Services/CompostingBinService.cs`, foram
removidos; `CollectCompost` não contém mais nenhum símbolo `harvested` em
produção. O build Release com o SonarAnalyzer como oráculo de erros conclui
sem S2583, e a suíte focalizada `CompostingBinServiceTests` passa integralmente.
Nenhum código de produção foi alterado neste encerramento.

Nota de escopo: a descrição da forma do código em `fix.md` está obsoleta em
relação ao estado atual, por refatoração posterior de `CollectCompost`
(~:156-235). A remoção do defeito, porém, está confirmada diretamente no código
atual: não há flag `harvested` nem caminho inalcançável correspondente.

## Checks Performed

| Check | Command / Action | Result | Notes |
|-------|------------------|--------|-------|
| Defeito removido — `harvested` ausente em produção | `grep 'harvested' LivingRoots/ --include='*.cs'` | **pass** | Único hit: `LivingRoots/Services/HarvestInventoryDelta.cs:14`, prosa de doc-comment. Nenhum símbolo de produção. |
| Oráculo S2583 — build Release | `GamePath=/home/luis/stardew-assemblies dotnet build LivingRoots/LivingRoots.csproj -c Release -m:1` | **pass** | 0 erros; nenhum S2583. SonarAnalyzer.CSharp 10.38.0.16364 + TreatWarningsAsErrors atua como oráculo S2583. Único warning: System.Collections.Immutable 11.0.0 (TFM), fora de escopo e não é S2583. |
| Regressão focalizada | `dotnet test` com filtro `CompostingBinServiceTests` | **pass** | 43/43 aprovados, após `dotnet restore --locked-mode` (exit 0). Primeira tentativa falhou com NETSDK1005 por assets obsoletos net6.0 com `--no-restore`; resolvido pelo restore. |
| Nenhum código de produção alterado neste encerramento | — | **pass** | Este fechamento apenas registra evidências; nenhuma mudança de produção foi feita nesta etapa. |
| Código atual de `CollectCompost` | Leitura de `LivingRoots/Services/CompostingBinService.cs` ~:156-235 | **pass** | Sem flag `harvested`; a descrição de forma de `fix.md` está obsoleta por refatoração posterior, mas a remoção do defeito se mantém. |

## Output Excerpts

```
$ grep 'harvested' LivingRoots/ --include='*.cs'
LivingRoots/Services/HarvestInventoryDelta.cs:14  (doc-comment prose — único hit)

$ GamePath=/home/luis/stardew-assemblies dotnet build LivingRoots/LivingRoots.csproj -c Release -m:1
Build succeeded, 1 Warning(s) 0 Error(s), 20.88s
(único warning: System.Collections.Immutable 11.0.0 TFM targets — fora de escopo, não é S2583;
 SonarAnalyzer.CSharp 10.38.0.16364 + TreatWarningsAsErrors = oráculo S2583)

$ dotnet test (filtro CompostingBinServiceTests, após dotnet restore --locked-mode)
Passed 43, Failed 0, Skipped 0, Total 43
(primeira tentativa: NETSDK1005 stale net6.0 assets com --no-restore; resolvido pelo restore locked)
```

## Residual Risks

- **[INF]** O null-check de `binToHarvest` em `:218` é decidido pelo
  analyzer/build atual; se o SonarCloud sinalizar depois S2589 nesse ponto,
  reabrir como bug novo, separado.
- A forma descrita em `fix.md` está obsoleta devido à refatoração posterior de
  `CollectCompost`; este registro confirma a remoção do defeito no código
  atual, não a forma literal descrita em `fix.md`.

## Recommendation

**Encerrar o bug — verified.** A flag `harvested` desapareceu de produção
(único hit restante é prosa em doc-comment), o build Release-oráculo conclui
com 0 erros e sem S2583, e os 43 testes de `CompostingBinServiceTests` passam.
