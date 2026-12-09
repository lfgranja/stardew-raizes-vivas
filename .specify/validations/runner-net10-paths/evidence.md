# Evidence — fix caminhos Runner net10.0

| Passo | Comando/ação | Saída observada (2026-12-08, worktree própria) | Resultado |
|---|---|---|---|
| 1 sintaxe | `bash -n` nos 4 scripts | `BASH_SYNTAX_OK` | PASS |
| 2 build limpo | `dotnet build LivingRoots.Verification.Runner -c Release -m:1` | `0 Warning(s) 0 Error(s)`; existe `bin/Release/net10.0/LivingRoots.Verification.Runner.dll`; `bin/Release/net6.0/` inexistente | PASS |
| 3 smoke focado | `SMOKE_SKIP_INTEGRATION=1 bash scripts/tests/run-all.sh test-evidence.sh test-verdict.sh` | `2 files, 2 passed, 0 failed`, RC=0 (verdict 45/45) | PASS |
| 4 remoto | `gh pr checks --watch` no head exato do PR | registrado no corpo/comentário do PR após observação | ver PR |

Nota: no checkout principal existem DLLs `net6.0` legados (builds antigos, gitignored) que mascaravam o defeito — por isso a prova acima foi feita em worktree limpa, sem nenhum `net6.0/`.
