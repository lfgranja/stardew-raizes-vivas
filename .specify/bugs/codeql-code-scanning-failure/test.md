# Bug Verification: CodeQL code scanning — job verde com categorias distintas

- **Slug**: codeql-code-scanning-failure
- **Assessment**: ./assessment.md
- **Fix**: ./fix.md
- **Result**: verified
- **Natureza**: verificação retrospectiva do closure BF-08 (2026-12-09). Os resultados abaixo são os outputs `[EV]` fornecidos pelo orquestrador, transcritos fielmente; nenhum gate, build ou teste foi reexecutado por este closure (instrução explícita do assignment).

## Resumo

O job `Quality Gate / codeql` passa no run `41269515115` (conclusão `success`), e a configuração atual do workflow elimina as condições que levantavam as hipóteses do assessment: categorias SARIF distintas (`csharp` em `.github/workflows/quality-gate.yml:171` vs. `semgrep` em `:61`), permissão `security-events: write` (`:155-157`) e step de anotações (`:173-197`) que trata a saída em diretório do CodeQL v4 sem falhar.

## Checks Performed

| Check | Comando / Ação | Resultado | Notas |
|---|---|---|---|
| CI pós-correção — run CodeQL | `[EV]` `gh run view 41269515115` | **pass** | Conclusão `success` (evidência 3 do contrato `[EV]`, 2026-12-09). Mesmo run verde registrado no slug irmão `codeql-sarif-directory-error/test.md`. |
| Categoria CodeQL | leitura de `.github/workflows/quality-gate.yml:167-171` | **pass** | `category: "csharp"` em `:171`, com `output: codeql-results.sarif` em `:170`. |
| Categoria Semgrep distinta | leitura de `.github/workflows/quality-gate.yml:56-61` | **pass** | `category: semgrep` em `:61` — distinta de `csharp`, sem conflito de upload. |
| Permissões | leitura de `.github/workflows/quality-gate.yml:155-157` | **pass** | `contents: read` + `security-events: write`. |
| Step de anotações tolerante a diretório | leitura de `.github/workflows/quality-gate.yml:173-197` | **pass** | `:181-182` glob `*.sarif` quando diretório; `:183-184` arquivo único; `:178-179`/`:185-186` saída `0` quando ausente/vazio. |
| Build (contexto `[EV]`) | `[EV]` `GamePath=/home/luis/stardew-assemblies dotnet build LivingRoots/LivingRoots.csproj -c Release -m:1` (2026-12-09) | **pass** | `Build succeeded`, 1 warning (nota de TFM do `System.Collections.Immutable` 11.0.0, apenas informativa), 0 erros. Contexto de oráculo S3776: SonarAnalyzer.CSharp 10.38.0.16364 no csproj + `TreatWarningsAsErrors` em `Directory.Build.props` — registrado como pano de fundo, não como check deste slug. |
| Novo/atualizado testes | — | **n/a** | Nenhum, conforme `assessment.md:39-40` — configuração de CI. |

## Excertos de saída (transcrição `[EV]`)

```
[EV] (3) CodeQL: gh run view 41269515115 → conclusion success

[EV] (1) Build: GamePath=/home/luis/stardew-assemblies
     dotnet build LivingRoots/LivingRoots.csproj -c Release -m:1
     → Build succeeded, 1 Warning(s) (System.Collections.Immutable 11.0.0 TFM targets note only), 0 Error(s)
```

Linhas correntes verificadas por leitura direta neste closure: `.github/workflows/quality-gate.yml:61` (`category: semgrep`), `:155-157` (permissões), `:161-165` (init v4, C#, `build-mode: none`), `:167-171` (analyze, `category: "csharp"`), `:173-197` (anotações).

## Riscos residuais

- **A causa-raiz do run original `41198874549` nunca foi confirmada** — o assessment a deixou como `[NEEDS CLARIFICATION]` (`assessment.md:21,48`). Esta verificação confirma o estado atual e o run verde posterior; não reconstrói o log daquela falha.
- **Sobreposição com `codeql-sarif-directory-error`**: o mesmo run `41269515115` sustenta os dois slugs. Fechar este slug não deve ser lido como evidência independente e adicional — é a mesma evidência de CI, sob hipóteses complementares (categorias/permissões aqui; diretório v4 lá).
- **Nenhum teste automatizado guarda o workflow**: se uma categoria for reutilizada ou a permissão removida, a regressão só aparece no próximo run agendado/push do Quality Gate.
- **Evidência `[EV]` não reexecutada**: por instrução do closure BF-08, gates/builds/testes foram pulados; os resultados acima são transcrição fiel dos outputs do orquestrador de 2026-12-09, não re-execução deste agente.

## Recomendação

**Fechar o bug — verified.** O job CodeQL passa no run `41269515115`, as categorias `csharp` (`:171`) e `semgrep` (`:61`) são distintas, a permissão de code scanning está presente e o step de anotações (`:173-197`) trata corretamente a saída em diretório do CodeQL v4. Este closure não alterou nenhum código de produção — apenas registrou retrospectivamente a correção já presente na árvore.
