# Test Roadmap — PR consolidado Dependabot (865/862/861/863/858 + pin)

## Scope

- Base PRs (all https://github.com/lfgranja/stardew-raizes-vivas/pull/<N>):
  #861 NetAnalyzers 11.0.100→11.0.101 (3 projects; subsumes #859),
  #863 System.Collections.Immutable 11.0.0→11.0.1 (LivingRoots+Verification;
  subsumes #860), #862 Microsoft.NET.Test.Sdk 18.12.0→18.13.0 (Tests),
  #865 xunit.runner.visualstudio 4.0.1→4.0.2 (Tests),
  #858 actions/upload-artifact v4→v7 (.github/workflows/verify-scenario.yml).
- Cherry-picked dependabot commits onto `dev@a2607af` (post-#864, which
  removed the NU1903/CVE-2026-128145 restore failure from the base).
- Companion fix: `NETANALYZERS_VERSION = "11.0.101"` in
  `scripts/quality-gate/tests/test_analyzer_config.py` (pre-fix failure
  observed in CI on #859/#861: `assert '11.0.101' == '11.0.100'`). Plus
  `AGENTS.md` pin inventory lines (STJ/NetAnalyzers/Test SDK/runner/Immutable)
  — closes the P3 advisory from the #864 ACR.
- No C# source changes.

## Preconditions

1. Worktree `.specify/queue/worktrees/dep-consolidado`, branch
   `fix/dependabot-consolidado-2026-12-11` off `origin/dev` (`a2607af`).
2. `GamePath=/home/luis/stardew-assemblies` for local restore.

## Steps and expected results

1. **Pin contract test (local)**
   `PYTHONPATH=scripts/quality-gate python3 -m pytest scripts/quality-gate/tests/test_analyzer_config.py -q`
   Expected: all pass with NetAnalyzers 11.0.101 in all projects.
2. **Full quality-gate python suite (local)**
   `PYTHONPATH=scripts/quality-gate python3 -m pytest scripts/quality-gate/tests -q`
   Expected: all pass.
3. **Locked-mode restore (local)**
   `GamePath=/home/luis/stardew-assemblies dotnet restore --locked-mode -m:1`
   Expected: RC=0, no NU1903/NU1008; locks agree with all bumped csprojs.
4. **Remote required checks at exact head**
   `gh pr checks --watch` RC=0; `sdd-gate` + `Build and Test` SUCCESS
   (full suite on Test.Sdk 18.13.0 + runner 4.0.2).
5. **Remote Quality Gate at exact head**
   `static` (pin contract), `sca` (no CVE), `build-analysis` (locked
   restore + coverage), `gate` SUCCESS; `verify` SUCCESS (exercises
   upload-artifact@v7 step in verify-scenario.yml).
6. **Hygiene diff**: `git diff --stat origin/dev...HEAD` = only csproj,
   lock files, test_analyzer_config.py, AGENTS.md, validation docs.
7. **Independent ACR**: clean-context reviewer, blind to author claims;
   verdict posted on the PR; deterministic blockers fixed within 2 rounds.
