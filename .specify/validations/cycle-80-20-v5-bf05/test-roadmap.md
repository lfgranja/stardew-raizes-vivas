# Test Roadmap — BF-05 (latent slice)

## Cabeçalho

- **Slug:** `cycle-80-20-v5-bf05`
- **Sessão:** `20261209T031723Z-lrv-orchestration-v5-anti-loop`
- **Branch:** `fix/bf05-audit-emitter`
- **Base:** `origin/dev` em `dba967e`
- **Data:** 2026-12-09

## Escopo

Somente a fatia latente do BF-05:

- Emissor canônico de auditoria (`timestamp`/`status`/`runId`) em `scripts/lib/logging.sh`;
- Emissão 401/403 em `scripts/lib/acquisition.sh`;
- `audit_store_export` em `scripts/lib/retention.sh`;
- Fiação em `.github/workflows/verify-scenario.yml`: `RUNNER_LOG_DIR` + export + artifact;
- Testes: novo `scripts/tests/test-audit-store.sh` e ajustes em `test-acquisition.sh` / `test-retention.sh` (e `test-redaction.sh` quando aplicável).

Superfície headless de scripts/CI, sem UI — probes determinísticos de CLI são justificadas.

### Fora de escopo (explícito)

- Fechar a issue 523 (owner store/variável);
- Implementação de https push.

## Pré-condições

- `bash` disponível;
- `python3` disponível para asserções JSON nos testes;
- Nenhum `GamePath` necessário para os testes de shell.

## Passos numerados

### 1. Suíte direta da fatia BF-05

- **Comando exato:** `bash scripts/tests/run-all.sh test-audit-store.sh test-acquisition.sh test-retention.sh test-redaction.sh`
- **Resultado esperado:** todos os testes nomeados passam (exit 0), incluindo o novo `test-audit-store.sh`.
- **Automatizável:** sim.

### 2. Smoke subset relacionado (somente se existir)

- **Comando exato:** `ls scripts/tests`
- **Resultado esperado:** listar os arquivos presentes em `scripts/tests/` antes de decidir o subconjunto. Se `test-logging.sh` existir, executá-lo em seguida com `bash scripts/tests/run-all.sh test-logging.sh`; se não existir, registrar a ausência observada como nota e não falhar o passo por esse motivo. Na ausência de confirmação de existência, o conjunto obrigatório permanece o passo 1, com os quatro arquivos nomeados apenas.
- **Automatizável:** sim (listagem); condicional quanto a `test-logging.sh`.

### 3. Gate SDD

- **Comando exato:** `python3 scripts/ci/sdd-gate.py`
- **Resultado esperado:** `PASS` (exit 0).
- **Automatizável:** sim.

### 4. Documentação do verify-scenario

- **Comando exato:** `bash scripts/verify-scenario.sh --check-docs`
- **Resultado esperado:** exit 0.
- **Automatizável:** sim.

### 5. Sanidade do YAML do workflow

- **Comando exato:** `python3 -c "import yaml; yaml.safe_load(open('.github/workflows/verify-scenario.yml'))"`
- **Resultado esperado:** se `pyyaml` estiver disponível, o load conclui sem exceção e exit 0. Se `pyyaml` não estiver disponível, registrar `skip-with-note` (módulo ausente) em vez de marcar falha do workflow; a sanidade do YAML fica para o gatilho do CI.
- **Automatizável:** sim, condicionado à disponibilidade de `pyyaml`; caso contrário, skip-with-note.

### 6. Limpeza da árvore

- **Comando exato:** `git status --short`
- **Resultado esperado:** árvore limpa, exceto `.omp` preservado quando presente.
- **Automatizável:** sim.

## Rollback

- Se o PR ainda não foi mergeado: fechar o PR sem merge.
- Se já foi mergeado e precisar reverter: `git revert` do merge commit na branch de destino, seguido da repetição dos passos 1, 3 e 4.

## Plano de evidências

- Saída completa (stdout/stderr + exit code) dos passos 1–6 anexada ao PR/registro da validação;
- Para o passo 2, a listagem de `scripts/tests/` e, quando aplicável, a nota de ausência de `test-logging.sh`;
- Para o passo 5, registrar explicitamente `pyyaml` disponível (exit 0) ou `skip-with-note`;
- Nenhum resultado é pré-declarado neste roadmap: cada passo só é marcado como passou após a evidência correspondente ser anexada.
