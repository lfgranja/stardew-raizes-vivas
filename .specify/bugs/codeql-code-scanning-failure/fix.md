# Bug Fix: CodeQL code scanning — categorias distintas e anotações sobre saída em diretório (registro retrospectivo)

- **Slug**: codeql-code-scanning-failure
- **Assessment**: ./assessment.md
- **Status**: applied (correção pré-existente na árvore; este arquivo é registro retrospectivo do closure BF-08, 2026-12-09)
- **Declaração de comportamento preservado**: nenhum código de produção foi alterado por este closure — apenas `fix.md`/`test.md` deste diretório.

## Natureza retrospectiva (honestidade de proveniência)

Este arquivo **não** é contemporâneo à correção. Ele foi redigido no closure BF-08 (ciclo 80/20 v5) sobre a árvore já corrigida (`origin/dev` `d39a6d8`, branch de trabalho `fix/bf08-bug-closures`), citando as linhas atuais verificadas por leitura direta. Nenhum commit contemporâneo é reivindicado aqui; a evidência de CI é transcrita dos outputs `[EV]` fornecidos pelo orquestrador (ver `test.md`).

## Resumo

O job `Quality Gate / codeql` falhava (run `41198874549`, job `124530776150`, conforme `assessment.md:5,11`). A configuração atual em `.github/workflows/quality-gate.yml` resolve as hipóteses levantadas no assessment:

1. **Categorias SARIF distintas** — elimina o conflito de upload entre CodeQL e Semgrep, hipótese (1) de `assessment.md:30`: `category: "csharp"` em `:171` (step analyze) versus `category: semgrep` em `:61` (upload do Semgrep, `:56-61`).
2. **Permissão de code scanning presente** — hipótese (3) de `assessment.md:30`: `security-events: write` em `:155-157`, junto de `contents: read`.
3. **Step de anotações tolerante à saída em diretório do CodeQL v4** — `:173-197`: se `codeql-results.sarif` (`:177`) é diretório, coleta `*.sarif` ordenados via glob (`:181-182`); se é arquivo, trata como arquivo único (`:183-184`); se não existe ou está vazio, sai `0` (`:178-179`, `:185-186`) em vez de falhar.

## Relação com o slug irmão `codeql-sarif-directory-error` (declarada honestamente)

O defeito central do step de anotações — tratar a saída em diretório do CodeQL v4 como arquivo único (`IsADirectoryError`) — foi corrigido e verificado **separadamente** no slug irmão `.specify/bugs/codeql-sarif-directory-error/` (`fix.md` status `applied`, 2026-11-01; `test.md` verified com o mesmo run `41269515115`). Este slug (`codeql-code-scanning-failure`) era a hipótese mais ampla de "falha de code scanning" do run `41198874549`, incluindo o possível conflito de categorias entre os dois uploads SARIF. Os dois slugs convergem para a mesma correção no mesmo workflow: aqui se registra o lado "categorias distintas + permissões" e lá se registrou o lado "diretório vs. arquivo". Nenhum dos dois deve ser lido como tendo corrigido, sozinho, o workflow inteiro — a árvore atual é que satisfaz as duas condições ao mesmo tempo.

## Mudanças

| Arquivo | Mudança | Notas |
|---|---|---|
| `.github/workflows/quality-gate.yml` | já corrigido na árvore (não alterado por este closure) | init/analyze C# `:161-171`; anotações `:173-197`; categoria `csharp` `:171`; upload Semgrep com categoria `semgrep` `:56-61`; permissões `:155-157` |
| `.specify/bugs/codeql-code-scanning-failure/fix.md` | added | Este registro retrospectivo. |
| `.specify/bugs/codeql-code-scanning-failure/test.md` | added | Verificação com evidências `[EV]` do orquestrador. |

Nenhum código de produção, teste ou workflow foi tocado por este closure.

## Destaques da correção (linhas atuais verificadas por leitura)

```yaml
# .github/workflows/quality-gate.yml:155-171 — permissões + init + analyze
permissions:
  contents: read
  security-events: write          # :157
...
- name: CodeQL init
  uses: github/codeql-action/init@v4
  with:
    languages: csharp
    build-mode: none
- name: CodeQL analyze
  uses: github/codeql-action/analyze@v4
  with:
    output: codeql-results.sarif
    category: "csharp"             # :171
```

```yaml
# .github/workflows/quality-gate.yml:56-61 — Semgrep usa categoria própria, distinta
- name: Upload Semgrep SARIF
  uses: github/codeql-action/upload-sarif@v4
  with:
    sarif_file: semgrep.sarif
    category: semgrep              # :61 — distinta de "csharp" (:171)
```

```python
# .github/workflows/quality-gate.yml:173-197 (resumo) — anotações tratam diretório v4
path = "codeql-results.sarif"
if not os.path.exists(path):
    raise SystemExit(0)
if os.path.isdir(path):
    sarif_files = sorted(glob.glob(os.path.join(path, "*.sarif")))   # :181-182
else:
    sarif_files = [path]                                            # :183-184
```

## Testes adicionados ou atualizados

Nenhum, conforme `assessment.md:39-40` ("None (CI config)"). A verificação é o run de CI do próprio workflow (ver `test.md`).

## Desvios do assessment

1. **A causa-raiz exata do run `41198874549` permaneceu `[NEEDS CLARIFICATION]` no assessment** (`assessment.md:21,48`) e não é reconstruída retrospectivamente aqui. O que se verifica é o estado atual: categorias distintas, permissões corretas e step de anotações tolerante — condições sob as quais o job passa (run `41269515115`, ver `test.md`).
2. **Sobreposição com o slug irmão** declarada acima, em vez de fingir independência: o mesmo run `41269515115` é a evidência de sucesso dos dois slugs, e a correção do step de anotações pertence ao registro de `codeql-sarif-directory-error`.

## Acompanhamentos

- Manter as duas categorias distintas (`csharp` vs. `semgrep`) se novos uploads SARIF forem adicionados ao workflow — reutilizar uma categoria existente reintroduz a hipótese de conflito.
- Nenhuma ação tomada por este closure além deste registro.
