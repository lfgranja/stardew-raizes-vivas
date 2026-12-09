# Bug Fix (retrospectivo): SonarCloud S3776 — `CompostingBinService.AddWaste` decomposto

- **Slug**: composting-addwaste-complexity
- **Assessment**: ./assessment.md (verdict: valid, severity: medium)
- **Status**: fechado por refatoração posterior — registro retrospectivo
- **Registrado**: 2026-12-09 (base `origin/dev` `d39a6d8`, branch `fix/bf08-bug-closures`)

> **Registro retrospectivo:** este documento foi escrito em 2026-12-09, após o código atual
> já conter a decomposição. Não afirma nem inventa commits contemporâneos à assessment
> (2026-11-01): cita apenas o código vigente verificado nesta leitura e as evidências
> fornecidas pelo orquestrador. **Nenhum código de produção foi alterado por este fechamento.**

## Summary

O defeito S3776 (complexidade cognitiva acima do limiar em `AddWaste`) está fechado no código
atual porque o método foi dividido: `AddWaste` é hoje um wrapper curto que abre o lock apenas
para a mutação (`TryAddWasteInternal`) e aplica os efeitos colaterais fora do lock
(`ApplyAddWasteResult` → `ApplyRejectedAddWaste`/`ApplyAcceptedAddWaste`). A evidência
decisiva é o oráculo de build com `SonarAnalyzer.CSharp` + `TreatWarningsAsErrors`
(ver `test.md`): build Release sem erro S3776.

## Estado atual verificado

Leitura de `LivingRoots/Services/CompostingBinService.cs` nesta sessão:

| Trecho | Linhas | Papel |
|---|---|---|
| `AddWaste` (wrapper público) | `:61-72` | Obtém a chave, chama `TryAddWasteInternal` sob `lock (_lock)` (`:66-69`) e aplica o resultado fora do lock (`:71`) |
| `TryAddWasteInternal` | `:88-105` | Núcleo sob lock: `GetOrCreateBin`, rejeita se estado ≠ `Empty`, valida resíduo orgânico, marca `Processing` |
| `ApplyAddWasteResult` | `:107-119` | Despacha rejeitado/aceito; noop (não-`Empty`) sem efeito colateral |
| `ApplyRejectedAddWaste` | `:121-127` | Som de cancelamento, shake do bin, log Trace |
| `ApplyAcceptedAddWaste` | `:138-142` | Log Trace da transição `Empty → Processing` |

O tipo `AddWasteResult` (noop/accept/reject, `:144-154`) é o que permite separar a decisão
(dentro do lock) da aplicação (fora do lock) sem ramificação duplicada no wrapper.

## Changes

| File | Change | Notes |
|---|---|---|
| `LivingRoots/Services/CompostingBinService.cs` | *(refatoração posterior à assessment, já presente no código atual)* | Decomposição descrita acima; não é uma alteração deste fechamento |
| `.specify/bugs/composting-addwaste-complexity/fix.md` | added | Este registro retrospectivo |
| `.specify/bugs/composting-addwaste-complexity/test.md` | added | Verificação com as saídas [EV] do orquestrador |

Nenhum código de produção, nenhum teste foi alterado por este fechamento — apenas a
documentação do bug.

## Deviations from Assessment

1. **Fechamento retrospectivo, não fix contemporâneo.** A assessment é de 2026-11-01 e o código
   atual já estava decomposto quando lido em 2026-12-09. Não é possível, a partir desta leitura,
   atribuir a decomposição a um commit específico — e este registro não o faz.
2. **Helpers com nomes da implementação, não da proposta.** A decomposição vigente usa
   `TryAddWasteInternal`/`ApplyAddWasteResult`/`ApplyRejectedAddWaste`/`ApplyAcceptedAddWaste`,
   separando mutação sob lock de efeitos fora do lock — a forma que o código atual tomou.

## Follow-ups

- Nenhum follow-up de código. O número cognitivo exato de cada método não foi recomputado;
  `[NV]` registrado em `test.md` — o oráculo de build substitui essa medição.
