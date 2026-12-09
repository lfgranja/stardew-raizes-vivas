# Bug Fix (retrospectivo): SonarCloud S3776 — complexidade de `CollectCompost` (linha ~607)

- **Slug**: composting-607-complexity
- **Assessment**: ./assessment.md (verdict: valid, severity: medium; complexidade cognitiva 19 > 15)
- **Status**: fechado por refatoração posterior — registro retrospectivo
- **Registrado**: 2026-12-09 (base `origin/dev` `d39a6d8`, branch `fix/bf08-bug-closures`)

> **Registro retrospectivo:** este documento foi escrito em 2026-12-09, após o código atual
> já conter a extração. Não afirma nem inventa commits contemporâneos à assessment
> (2026-11-01): cita apenas o código vigente verificado nesta leitura e as evidências
> fornecidas pelo orquestrador. **Nenhum código de produção foi alterado por este fechamento.**

## Summary

O defeito S3776 de `CollectCompost` (complexidade cognitiva 19 > 15 na assessment) está
fechado no código atual: a transição de sucesso da colheita foi extraída para
`ApplyHarvestSuccess`, e as ações pós-lock (recusa de inventário, som/log de sucesso)
ficaram fora do escopo crítico. A evidência decisiva é o oráculo de build com
`SonarAnalyzer.CSharp` + `TreatWarningsAsErrors` (ver `test.md`): build Release sem erro S3776.

> **Nota:** a linha ~607 da assessment é a localização **pré-refatoração**. No arquivo atual
> (769 linhas), a linha 607 cai dentro de `TryLoadBinRecord` — não confundir.

## Estado atual verificado

Leitura de `LivingRoots/Services/CompostingBinService.cs` nesta sessão:

| Trecho | Linhas | Papel |
|---|---|---|
| `CollectCompost` | `:156-236` | Guardas de estado/idempotência, dry-run de capacidade, concessão com rollback, ações pós-lock |
| Sucesso sob lock | `:218-223` | `OutputGranted = true` → `ApplyHarvestSuccess(binToHarvest)` → restaura a flag |
| Recusa pós-lock | `:226-231` | Mensagem traduzida + log Warn; retorno 0 |
| `ApplyHarvestSuccess` | `:238-250` | Extração: `Ready → Empty`, limpa entrada/flags, incrementa `MaturationLevel` (com teto) |

## Changes

| File | Change | Notes |
|---|---|---|
| `LivingRoots/Services/CompostingBinService.cs` | *(refatoração posterior à assessment, já presente no código atual)* | Extração de `ApplyHarvestSuccess`; não é uma alteração deste fechamento |
| `.specify/bugs/composting-607-complexity/fix.md` | added | Este registro retrospectivo |
| `.specify/bugs/composting-607-complexity/test.md` | added | Verificação com as saídas [EV] do orquestrador |

Nenhum código de produção, nenhum teste foi alterado por este fechamento — apenas a
documentação do bug.

## Deviations from Assessment

1. **Fechamento retrospectivo, não fix contemporâneo.** A assessment é de 2026-11-01 e o código
   atual já estava extraído quando lido em 2026-12-09. Não é possível, a partir desta leitura,
   atribuir a extração a um commit específico — e este registro não o faz.
2. **Helper nomeado `ApplyHarvestSuccess`, não `TryHarvestCompost`.** A assessment propunha
   extrair `TryHarvestCompost`/`ApplyHarvestSuccess`; a implementação vigente manteve a
   tentativa/concessão em `CollectCompost` e extraiu apenas a transição de estado
   (`ApplyHarvestSuccess:238-250`), que é a metade incondicional do sucesso.

## Follow-ups

- Nenhum follow-up de código. O número cognitivo exato de `CollectCompost` não foi
  recomputado; `[NV]` registrado em `test.md` — o oráculo de build substitui essa medição.
