# Bug Fix (retrospectivo): SonarCloud S3776 — complexidade de `LoadData`

- **Slug**: composting-load-complexity
- **Assessment**: ./assessment.md (verdict: valid, severity: medium; complexidade cognitiva 32 > 15)
- **Status**: fechado por refatoração posterior — registro retrospectivo
- **Registrado**: 2026-12-09 (base `origin/dev` `d39a6d8`, branch `fix/bf08-bug-closures`)

> **Registro retrospectivo:** este documento foi escrito em 2026-12-09, após o código atual
> já conter a extração de helpers. Não afirma nem inventa commits contemporâneos à assessment
> (2026-11-01): cita apenas o código vigente verificado nesta leitura e as evidências
> fornecidas pelo orquestrador. **Nenhum código de produção foi alterado por este fechamento.**

## Summary

O defeito S3776 de `LoadData` (complexidade cognitiva 32 > 15 na assessment) está fechado no
código atual: o método foi achatado — constrói o cache temporário fora do lock, delega o loop
por localização a `LoadBinsForLocation`, o parsing/validação por registro a `TryLoadBinRecord`
e a checagem de contradição com o mundo a `IsWorldStateContradicting`, trocando o cache sob um
lock curto (Constitution III, comentário em `:472-476`). A evidência decisiva é o oráculo de
build com `SonarAnalyzer.CSharp` + `TreatWarningsAsErrors` (ver `test.md`): build Release sem
erro S3776.

## Estado atual verificado

Leitura de `LivingRoots/Services/CompostingBinService.cs` nesta sessão:

| Trecho | Linhas | Papel |
|---|---|---|
| `LoadData` | `:460-516` | Achado: carrega dados, monta cache temporário fora do lock (`:477-495`), troca sob lock (`:497-504`), poda órfãos (`:507`), catch externo estreito (`:512-515`) |
| `LoadBinsForLocation` | `:573-592` | Loop por bin com try/catch por registro; delega a `TryLoadBinRecord` |
| `TryLoadBinRecord` | `:594-627` | Parse da chave, quarentena T060 (Ready sem proveniência, `:601-606`), poda T079 via `IsWorldStateContradicting` (`:609-613`), construção do modelo com clamps |
| `IsWorldStateContradicting` | `:629-642` | Ausência de provider/location não é contradição; objeto ausente ou `ItemId` diverso é |

## Changes

| File | Change | Notes |
|---|---|---|
| `LivingRoots/Services/CompostingBinService.cs` | *(refatoração posterior à assessment, já presente no código atual)* | Helpers descritos acima; não é uma alteração deste fechamento |
| `.specify/bugs/composting-load-complexity/fix.md` | added | Este registro retrospectivo |
| `.specify/bugs/composting-load-complexity/test.md` | added | Verificação com as saídas [EV] do orquestrador |

Nenhum código de produção, nenhum teste foi alterado por este fechamento — apenas a
documentação do bug. As regras T056/T060/T079 citadas na assessment permanecem visíveis no
código atual (`:264`, `:600`, `:608`; `:482-484` é a guarda T134 de payload nulo).

## Deviations from Assessment

1. **Fechamento retrospectivo, não fix contemporâneo.** A assessment é de 2026-11-01 e o código
   atual já estava extraído quando lido em 2026-12-09. Não é possível, a partir desta leitura,
   atribuir a extração a um commit específico — e este registro não o faz.
2. **Nomes de helpers da implementação.** A assessment sugeria `TryGetLocation`,
   `TryCreateBinStateFromRecord`, `ShouldQuarantineReadyRecord` etc. A implementação vigente
   usa `LoadBinsForLocation`/`TryLoadBinRecord`/`IsWorldStateContradicting`, mantendo as
   checagens T060/T079 inline em `TryLoadBinRecord` — a forma que o código atual tomou.

## Follow-ups

- Nenhum follow-up de código. O número cognitivo exato de `LoadData` não foi recomputado;
  `[NV]` registrado em `test.md` — o oráculo de build substitui essa medição.
