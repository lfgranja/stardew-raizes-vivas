# Bug Verification: Gate 3 capture path — funções existem, cenário 004 em machine-pass (obsolete-superseded)

- **Slug**: gate3-capture-path
- **Assessment**: ./assessment.md
- **Fix**: ./fix.md
- **Result**: verified (obsolete-superseded)
- **Natureza**: verificação retrospectiva do closure BF-08 (2026-12-09), por leitura/grep da árvore atual mais o bloco GATE3 já registrado no cenário 004. Nenhum gate/build/teste foi reexecutado por este closure.

## Resumo

A premissa do bug — o runner lança o jogo mas não tem caminho para capturar os três sinais obrigatórios (`assessment.md:11-15`), com seis funções inexistentes ou mal ligadas (`assessment.md:89-96`) — não descreve mais a árvore. Todas as seis funções existem nas linhas citadas; o `scripts/verify-scenario.sh` invoca diretamente cinco delas (`save_prepare`, `injection_run`, `signals_capture`, `verdict_evaluate_bundle`, `quit_run`); `evidence_record_attempt` existe e é exportada em `scripts/lib/evidence.sh`, sem chamada direta em `verify-scenario.sh` (ver ressalva abaixo), e o bloco GATE3 do cenário 004 registra `machine-pass`/`verdict=pass` com os três artefatos de sinal reais. Por isso o resultado é **verified (obsolete-superseded)**: o defeito foi superado pela implementação posterior do caminho de captura, não reproduz mais.

**Divulgação sobre o bundle:** o diretório `evidence-bundle-run-20261122T040544Z-738e` **não está presente neste checkout** (é gitignored; `ls` neste worktree retorna "No such file or directory", havendo apenas bundles antigos de 2026-11-04/07). Portanto a revalidação legado do bundle (`--verify-bundle` sobre aquele diretório específico) **não foi reexecutada** aqui — apoiamo-nos no registro contemporâneo do bloco GATE3 e nas notas append-only do cenário 004, que afirmam `--verify-bundle` exit 0 naquele run.

## Checks Performed

| Check | Comando / Ação | Resultado | Notas |
|---|---|---|---|
| `save_prepare` existe | grep `^save_prepare()` em `scripts/lib/` | **pass** | `scripts/lib/save.sh:180` (assessment: `not implemented`) |
| `injection_run` existe | grep `^injection_run()` | **pass** | `scripts/lib/injection.sh:276` |
| `signals_capture` existe | grep `^signals_capture()` | **pass** | `scripts/lib/signals.sh:441` |
| `quit_run` existe | grep `^quit_run()` | **pass** | `scripts/lib/quit.sh:94` |
| `verdict_evaluate` existe, aridade 5 | leitura de `scripts/lib/verdict.sh:68-76` | **pass** | Definição em `:74`; guarda `[[ $# -eq 5 ]]` em `:75`; chamada pura com 5 args em `:562` |
| `evidence_record_attempt` existe | grep `^evidence_record_attempt()` | **pass** | `scripts/lib/evidence.sh:40`; exportada em `:382`. **Ressalva:** nenhuma chamada direta localizada em `scripts/verify-scenario.sh` por grep — ver `fix.md` §Nota de honestidade. |
| Ligação no runner | grep dos nomes em `scripts/verify-scenario.sh` | **pass** | `save_prepare` `:300`; `injection_run` `:345`; `signals_capture` `:352`; `verdict_evaluate_bundle` `:370`; `quit_run` `:544` — chamadas diretas, sem `declare -F`/`\|\| true` |
| Cenário 004 machine-pass | leitura de `specs/004-playable-compost-loop/test.md:3-21` | **pass** | Bloco `GATE3:BEGIN/END`: `Status: machine-pass`, `Verdict: pass`, Run ID `run-20261122T040544Z-738e`, os três sinais (`soil-health-before-after.json`, `crop-phase-dump.json`, `smapi-log.txt`), `Honesty level: R` |
| Notas do run 738e | leitura de `specs/004-playable-compost-loop/test.md:39-43` | **pass** | Terceira tentativa: `verdict=pass`, `honestyLevel=R`, `signalsComplete/agree/thresholdsOk=true`, `--verify-bundle` exit 0; bloco promovido por `promotion_apply`, sem edição manual |
| Bundle legado presente neste checkout | `ls evidence-bundle-run-20261122T040544Z-738e` | **not-run / ausente** | Diretório gitignored e ausente nesta árvore — revalidação do bundle legado **não reexecutada** (divulgado no Resumo). Existência do caminho é evidenciada pelo bloco GATE3 e pelas notas append-only, não por re-leitura do bundle. |
| Novo/atualizado testes | — | **n/a** | Este closure não adicionou testes; as suítes shell do assessment (`assessment.md:127-143`) não foram reexecutadas por instrução do BF-08 (skip gates). |

## Excertos de saída

```
$ grep -n "^save_prepare()\|^injection_run()\|^signals_capture()\|^quit_run()\|^verdict_evaluate()\|^evidence_record_attempt()" scripts/lib/*.sh
scripts/lib/save.sh:180:save_prepare() {
scripts/lib/injection.sh:276:injection_run() {
scripts/lib/signals.sh:441:signals_capture() {
scripts/lib/quit.sh:94:quit_run() {
scripts/lib/verdict.sh:74:verdict_evaluate() {
scripts/lib/evidence.sh:40:evidence_record_attempt() {

$ ls evidence-bundle-run-20261122T040544Z-738e
ls: cannot access 'evidence-bundle-run-20261122T040544Z-738e': No such file or directory
```

Bloco GATE3 atual (`specs/004-playable-compost-loop/test.md:3-21`, resumo):

```
<!-- GATE3:BEGIN -->
- **Status**: machine-pass
- **Verdict**: pass
- **Run ID**: run-20261122T040544Z-738e
- **Commit**: 9c4ed61fe9b4dde2859fa103724b0242bb80248d
- **Signals**: SoilHealthState delta / Crop-phase delta / SMAPI log (3 artefatos)
- **Honesty level**: R
- **Claim**: machine-pass by automated headless run + multi-signal evidence
<!-- GATE3:END -->
```

## Riscos residuais

- **Bundle legado não revalidado neste checkout**: o diretório do run `738e` é gitignored e está ausente; a evidência é o bloco GATE3 promovido pelo runner e as notas append-only (`specs/004-playable-compost-loop/test.md:43`), não uma nova leitura dos artefatos. Se o bundle precisar ser auditado, ele precisa ser trazido de volta à máquina onde foi gerado.
- **`evidence_record_attempt` sem chamada direta localizada**: existe e está exportada (`scripts/lib/evidence.sh:40,382`), mas o grep não encontrou invocação em `scripts/verify-scenario.sh`. Não bloqueia o veredito obsolete-superseded (o caminho de captura produziu machine-pass), mas é uma ligação mais fraca que as outras cinco — registrada, não escondida.
- **`machine-pass` não é `verified` humano**: o próprio bloco declara `Reviewer: —` e as notas repetem "nenhuma atestação humana reivindicada" (`specs/004-playable-compost-loop/test.md:37,43`). Este slug trata da existência do caminho de captura, não da atestação humana do Gate 3.
- **Gaps de suporte antigos não reavaliados item a item**: ver `fix.md` §Desvios. O veredito apoia-se no evento machine-pass do cenário 004.

## Recomendação

**Fechar como verified (obsolete-superseded).** As seis funções declaradas ausentes/mal ligadas em `assessment.md:89-96` existem hoje (`save.sh:180`, `injection.sh:276`, `signals.sh:441`, `quit.sh:94`, `verdict.sh:74`, `evidence.sh:40`), o runner invoca diretamente cinco delas — `save_prepare`, `injection_run`, `signals_capture`, `verdict_evaluate_bundle`, `quit_run` (`verify-scenario.sh:300,345,352,370,544`); `evidence_record_attempt` existe e é exportada em `evidence.sh:40,382`, sem chamada direta localizada em `verify-scenario.sh` (ver ressalva no §Riscos residuais), e o cenário 004 registrou `machine-pass` com os três sinais (`specs/004-playable-compost-loop/test.md:3-21`). A ausência do bundle legado neste checkout é divulgada acima, não omitida. Este closure não alterou nenhum código de produção — apenas registrou retrospectivamente a superação do defeito.
