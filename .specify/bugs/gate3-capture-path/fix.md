# Bug Fix: Gate 3 capture path — funções declaradas ausentes agora existem e estão ligadas (superseded-obsolete)

- **Slug**: gate3-capture-path
- **Assessment**: ./assessment.md (2026-11-04)
- **Status**: superseded-obsolete (registro retrospectivo do closure BF-08, 2026-12-09)
- **Declaração de comportamento preservado**: nenhum código de produção foi alterado por este closure — apenas `fix.md`/`test.md` deste diretório.

## Natureza retrospectiva (honestidade de proveniência)

Este arquivo foi redigido no closure BF-08 (ciclo 80/20 v5) sobre a árvore já evoluída (`origin/dev` `d39a6d8`), verificando por leitura/grep as linhas atuais citadas. Não reivindica commits contemporâneos: registra que o estado descrito como bloqueador no assessment (`assessment.md:84-96`, "What is still missing") foi superado por implementações posteriores fora deste closure, e que o próprio cenário 004 alcançou `machine-pass` (ver `test.md`).

## Resumo

O assessment declarava seis funções ausentes ou mal ligadas (`assessment.md:89-96`). Na árvore atual, **todas existem** e o runner `scripts/verify-scenario.sh` invoca diretamente os passos de captura — sem o escape `declare -F`/`|| true` que produzia exit 0 com conjunto de sinais vazio. O veredito correto para este slug é portanto **superseded-obsolete**: a ausência de caminho de captura que definia o bug não descreve mais o sistema; um run headless real do cenário 004 produziu os três sinais obrigatórios com `verdict=pass` (bloco GATE3 em `specs/004-playable-compost-loop/test.md:3-21`).

## Tabela de funções (existência + ligação, verificadas por grep/leitura nesta árvore)

| Função | Definição atual | Ligação em `scripts/verify-scenario.sh` | Estado no assessment |
|---|---|---|---|
| `save_prepare` | `scripts/lib/save.sh:180` | chamada direta em `:300` (`save_prepare "$MILESTONE_SAVE" "$RUNNER_RUN_ROOT"`), falha vira exit de erro (`:301-310`) | `not implemented` (`assessment.md:91`) |
| `injection_run` | `scripts/lib/injection.sh:276` | chamada direta em `:345`, `inj_rc != 0` marca `RUN_EXIT=EXIT_ERRORED` | `not implemented` (`assessment.md:92`) |
| `signals_capture` | `scripts/lib/signals.sh:441` | chamada direta em `:352`, `sigcap_rc != 0` marca erro | `not implemented` (`assessment.md:93`) |
| `quit_run` | `scripts/lib/quit.sh:94` | chamada direta em `:544`, propaga `quit_rc` quando o run estava verde | `not implemented` (`assessment.md:94`) |
| `verdict_evaluate` | `scripts/lib/verdict.sh:74` (guarda de aridade `:75` — exatamente 5 argumentos) | via wrapper `verdict_evaluate_bundle` (`scripts/lib/verdict.sh:206,210`), invocado em `scripts/verify-scenario.sh:370`; a chamada pura com os 5 argumentos está em `scripts/lib/verdict.sh:562` | existia mas com aridade errada (`assessment.md:95`) |
| `evidence_record_attempt` | `scripts/lib/evidence.sh:40` | exportada no agrupamento de `scripts/lib/evidence.sh:382`; **não localizada chamada direta** em `scripts/verify-scenario.sh` por grep neste closure — ver nota de honestidade abaixo | existia mas nunca chamada (`assessment.md:96`) |

### Nota de honestidade sobre `evidence_record_attempt`

Grep por `evidence_record_attempt` em `scripts/` nesta árvore retorna apenas a definição (`scripts/lib/evidence.sh:40`) e a lista de exportação (`:382`) — nenhuma chamada direta em `scripts/verify-scenario.sh`. O subsistema de evidência é ligado no runner por outras funções (`evidence_init` em `scripts/verify-scenario.sh:246-247`, `evidence_write_claims` em `:381-385`, `evidence_finalize` em `:477-478`). Este registro **não** afirma uma ligação direta que o grep não encontrou; afirma apenas que a função existe, está exportada e que o caminho de captura/evidência como um todo produziu bundles verificáveis (ver `test.md`).

## Mudanças

| Arquivo | Mudança | Notas |
|---|---|---|
| `scripts/lib/save.sh`, `injection.sh`, `signals.sh`, `quit.sh`, `verdict.sh`, `evidence.sh` | já implementados na árvore (não alterados por este closure) | Ver tabela acima. |
| `scripts/verify-scenario.sh` | já ligado na árvore (não alterado por este closure) | Chamadas diretas `:300,345,352,370,544`; comentários no próprio arquivo registram a remoção do escape `declare -F` (ex.: `:342-344`). |
| `.specify/bugs/gate3-capture-path/fix.md` | added | Este registro retrospectivo. |
| `.specify/bugs/gate3-capture-path/test.md` | added | Verificação obsolete-superseded. |

## Destaques (linhas atuais verificadas)

```
scripts/lib/save.sh:180      save_prepare() {
scripts/lib/injection.sh:276 injection_run() {
scripts/lib/signals.sh:441   signals_capture() {
scripts/lib/quit.sh:94       quit_run() {
scripts/lib/verdict.sh:74    verdict_evaluate() {   # :75 exige exatamente 5 args
scripts/lib/evidence.sh:40   evidence_record_attempt() {
scripts/lib/evidence.sh:382  ... evidence_record_attempt ... (exportação)
scripts/lib/verdict.sh:562   verdict_evaluate "$signals_complete" "$signals_agree" \
                                 "$thresholds_ok" "$expected" "$farmhand_breach"

scripts/verify-scenario.sh:300 save_prepare ...
scripts/verify-scenario.sh:345 injection_run ...
scripts/verify-scenario.sh:352 signals_capture ...
scripts/verify-scenario.sh:370 verdict_evaluate_bundle ...
scripts/verify-scenario.sh:544 quit_run ...
```

## Desvios / gaps de suporte do assessment

Os gaps de suporte de `assessment.md:98-112` (stub `ModEntry.cs`, comandos `lr_*` inexistentes, save milestone `farm-year1-day5` ausente, placeholder `gamepath.lock.json`) não são reavaliados item a item por este closure — são anterioridades superadas pelo evento que importa para o veredito: o cenário 004 produziu `machine-pass` com os três sinais e `--verify-bundle` exit 0 (detalhe em `test.md`). Registra-se apenas que a premissa do slug ("runner has no capture path", `assessment.md:12-13`) não é mais verdadeira na árvore atual.

## Acompanhamentos

- Se `evidence_record_attempt` deve ser chamada diretamente pelo runner (e não apenas exportada), isso é um defeito novo e separado — não reabre este slug, cuja definição era a inexistência do caminho de captura.
- Nenhuma ação tomada por este closure além deste registro.
