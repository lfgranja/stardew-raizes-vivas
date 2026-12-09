# Test Roadmap — docs: AGENTS.md guide refresh

## Scope
- Arquivo único: `AGENTS.md` (73 inserções, 86 deleções vs `dev@e768a4f`).
- Origem: working tree sujo preservado por várias sessões; decisão do SWE (entrevista, Q2 = Opção A, 2026-12-08) de versionar a reescrita em vez de descartá-la ou deixá-la sem dono.
- Conteúdo: reescrita do guia do repositório — bandas de saúde sobem para a definição vigente (Poor [0,31), Moderate [31,71), Healthy [71,100], NaN≠0), camadas Domain/Services/Controllers/ModEntry, comandos com `GamePath`, estado sparse/NaN, CI/merge (dev/main) e o gap de deploy. Nenhum código muda.

## Steps
1. `git diff --stat -- AGENTS.md`: exatamente o `AGENTS.md`, 73+/86− (o PR total inclui este roadmap/evidence em `.specify/validations/agents-guide-refresh/`).
2. Revisão do diff integral: sem credenciais, sem instrução contradizendo `.editorconfig`/analyzers vigentes, caminhos reais do repo.
3. ACR independente do diff (factual, advisory).
4. Remoto no head exato: `sdd-gate` + `Build and Test` + `Quality Gate/*` verdes antes do merge em `dev`.

## Rollback
Reverter o merge commit; `dev` volta ao guia anterior sem nenhum efeito em código.
