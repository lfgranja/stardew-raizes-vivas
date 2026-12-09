# Test Roadmap — fix: caminhos do Runner net10.0 nos scripts

## Scope
- Origem: achado P1 da Agentic Code Review da promoção #839 (revisor `Review839`).
- O Runner foi retargetado para `net10.0` no ciclo #835, mas `scripts/lib/{verdict,evidence,scenario-validate}.sh` e `scripts/tests/test-verdict.sh` só procuravam `bin/{Release,Debug}/net6.0/LivingRoots.Verification.Runner.dll`. Num build limpo o DLL só existe em `net10.0/` e esses caminhos quebram (evidence rc=13 → passo 5 do release-gate; veredito `errored`).
- Correção: candidatos `net10.0` primeiro, `net6.0` como fallback (compatível com binários legados locais).

## Steps
1. `bash -n` nos 4 scripts — sintaxe válida.
2. Build limpo do Runner em Release — gera somente `bin/Release/net10.0/*.dll` (sem `net6.0/`).
3. `SMOKE_SKIP_INTEGRATION=1 bash scripts/tests/run-all.sh test-evidence.sh test-verdict.sh` nesse estado limpo — ambos PASS (prova que a descoberta net10 funciona sem DLL legado).
4. Remoto no head exato: `sdd-gate` + `Build and Test` + `Quality Gate/*` + `verify` verdes antes do merge em `dev`.
5. Pós-merge: promoção #839 absorve o fix via head `dev`; checks da promoção reobservados.

## Rollback
Reverter o commit do PR na branch (scripts apenas); nenhum dado/estado afetado.
