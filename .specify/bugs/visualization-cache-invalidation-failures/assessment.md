# Bug Assessment (RETROSPECTIVE): VisualizationCacheInvalidationInvariantsTests failures

> **RETROSPECTIVE — backfill do fechamento BF-08, escrito em 2026-12-09.**
> Este arquivo **não é contemporâneo ao defeito**: foi reconstruído em 2026-12-09, durante o
> fechamento BF-08, a partir do `fix.md`/`test.md` já existentes neste diretório (ambos de
> 2026-10-30) e do código atual de `OverlayRenderer.cs`. Nenhum commit contemporâneo é inventado
> aqui; onde o texto original de 2026-10-30 registrou `not-applied`/`failed`, este backfill o cita
> como tal e separa o estado atual (verificado no fechamento) do relato reconstruído.

- **Slug**: visualization-cache-invalidation-failures
- **Created**: 2026-12-09 (retrospective backfill — ver aviso acima; defeito documentado em 2026-10-30)
- **Source**: `./fix.md` e `./test.md` deste diretório; código atual em
  `LivingRoots/Services/Visualization/OverlayRenderer.cs`
- **Verdict**: valid (confirmado retrospectivamente — reconstrução, não veredito contemporâneo)
- **Severity**: medium

## Report

Os testes de propriedade `VisualizationCacheInvalidationInvariantsTests` falhavam (4 de 5) porque
a chave do cache de overlays de `OverlayRenderer.GetOverlays` **não incluía todas as dimensões
das quais a lista cacheada depende**: mudanças de conteúdo de saúde dos tiles, de opacidade e do
flag de padrões podiam não invalidar o cache, deixando edições invisíveis até a câmera se mover
(`test.md:30` original: "overlay opacity/health edits may stay invisible until camera moves").

Registro contemporâneo existente (citado, não reescrito): em 2026-10-30 o `fix.md` marcou
`**Status**: not-applied` (`fix.md:6`), com uma tentativa mínima de clamp de opacidade revertida
por quebrar testes adicionais de invalidação (`fix.md:10,16`), e o `test.md` marcou
`**Result**: failed` (`test.md:7`) — "4 failures, 1 pass (unchanged from baseline)" (`test.md:17,24`).
A correção foi deferida para T072 no âmbito da spec 011 (`fix.md:28,32`).

## Suspected Code Paths

- `LivingRoots/Services/Visualization/OverlayRenderer.cs` — `GetOverlays`: a condição de hit do
  cache compara viewport, limites do mapa e as dimensões da chave; os campos são
  `PerScreen<…>` (`_cachedVisibleTiles`, `_cachedPaletteGeneration`, `_cachedOpacity`,
  `_cachedShowPatterns` em `:72-75`), escritos ao reconstruir (`:560-563`).
- `VisualizationCacheInvalidationInvariantsTests` — os 4 testes de propriedade que falhavam são a
  especificação do comportamento esperado (`fix.md:20`: "existing property tests remain as the
  specification").

## Root Cause Hypothesis

**A chave do cache era incompleta em relação às entradas da lista.** Reconstruído a partir do
`fix.md` original: o assessment da época propunha estender a chave para incluir o snapshot de
saúde dos tiles, a opacidade e o flag de habilitado (`fix.md:28`), e o defeito era exatamente a
ausência dessas dimensões — o cache retornava a lista construída sob valores anteriores mesmo
quando tile-health, opacidade ou o flag de padrões haviam mudado. Confiança: alta (confirmada
pela leitura do código atual abaixo, que hoje inclui essas dimensões).

## Estado Atual do Código (verificado no fechamento BF-08, 2026-12-09)

A condição de hit do cache em `OverlayRenderer.cs:424-434` **hoje inclui** as dimensões que
faltavam, além de viewport (`:422`) e limites do mapa (`:423`):

| Dimensão | Linha | Comparação |
|----------|-------|------------|
| Conteúdo dos tiles visíveis (tile-health snapshot) | `:424` | `VisibleTilesEqual(_cachedVisibleTiles.Value, visibleTiles)` |
| Geração da paleta | `:425` | `_cachedPaletteGeneration.Value == paletteGeneration` |
| Opacidade | `:426` | `ApproximatelyEqual(_cachedOpacity.Value, opacity)` |
| Padrões habilitados (flag) | `:427` | `_cachedShowPatterns.Value == configuredShowPatterns` |
| Modo de degradação | `:428` | `string.Equals(_cachedDegradationMode.Value, degradationMode, Ordinal)` |
| Cor de tile desconhecido | `:429` | `_cachedUnknownColor.Value == unknownColor` |
| Versão do mulch | `:431` | `_cachedMulchVersion.Value == (_mulchService?.MulchVersion ?? 0)` |

Isso corresponde ao próprio comentário do bloco (`:415-418`: hit somente quando viewport, limites,
conteúdo de tile-health, geração de paleta e valores de configuração estão inalterados) e é
perspectivado no campo `locationName` (`:430`), entre a cor de desconhecido e a versão do mulch.
Evidência do fechamento (`[EV]` do orquestrador, 2026-12-09): `dotnet test` com filtro
`VisualizationCacheInvalidationInvariantsTests` → **Passed 5/5** — contraste com o 4 falhas/1 pass
registrado em 2026-10-30 em `test.md:17,24`. Este backfill apenas registra esse contraste; o
`test.md` original não foi editado.

## Expected vs Preserved Behavior

**Comportamento esperado** (a especificação dos testes de propriedade):

- Mudança em qualquer dimensão da chave — conteúdo dos tiles, geração da paleta, opacidade,
  flag de padrões, modo de degradação, cor de desconhecido, nome do local ou versão do mulch —
  invalida o cache e força a reconstrução da lista na mesma chamada: edições de
  opacidade/saúde ficam visíveis imediatamente, sem depender de movimento de câmera.

**Comportamento preservado:**

- Com todas as dimensões iguais, o hit continua retornando a lista cacheada
  (`return cachedOverlays`, `:433`) — nenhum custo de rebuild nem mudança de referência quando
  nada mudou.
- O clamp de opacidade tentado e revertido em 2026-10-30 (`fix.md:16`) **não** foi reintroduzido:
  a opacidade entra na chave como valor configurado (comparação aproximada em `:426`), e a
  referência a `ModConstants.PatternMinOpacity` segue apenas em comentário (`test.md:31`
  original), sem alterar o comportamento runtime por meio deste fechamento.
- **Nenhum código de produção foi alterado pelo fechamento BF-08** — este backfill é apenas
  documentação retrospectiva.

## Proposed Remediation

A remediação proposta na época, reconstruída do `fix.md` original (`:28,32`): estender a chave do
cache em `OverlayRenderer.GetOverlays` para incluir snapshot de tile-health, opacidade e flag de
habilitado (T072), verificando que os 4 testes de propriedade passam. O código atual
(`:424-434`) reflete essa extensão — acrescida das dimensões de degradação, cor de desconhecido,
local e versão do mulch — e o `[EV]` de 2026-12-09 registra 5/5 testes passando.

## Risks

- Comparar conteúdo de tiles a cada chamada (`VisibleTilesEqual`, `:424`) troca custo de CPU em
  troca de correção de invalidação; custo aceito pelo desenho atual.
- A comparação aproximada de opacidade (`ApproximatelyEqual`, `:426`) define uma tolerância:
  mudanças menores que ela não invalidam — comportamento intencional do código atual.
- O armazenamento `PerScreen<T>` e a fronteira de frame de degradação exigiam cuidado na
  implementação original (`fix.md:28`); qualquer extensão futura da chave deve seguir o mesmo
  cuidado.

## Open Questions

- Nenhuma questão em aberto reconstruída do material de 2026-10-30 além da implementação de T072,
  endereçada pelo estado atual das linhas `:424-434` e pelo `[EV]` 5/5 de 2026-12-09.
  Qualquer dúvida contemporânea original não registrada em `fix.md`/`test.md` não é inventada
  aqui.
