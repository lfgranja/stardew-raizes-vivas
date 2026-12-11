# Test Roadmap — PR #864: System.Text.Json 11.0.1

## Scope

- PR: https://github.com/lfgranja/stardew-raizes-vivas/pull/864
- Change: bump `System.Text.Json` from `11.0.0` to `11.0.1` in
  `LivingRoots.Tests/LivingRoots.Tests.csproj` (+ `packages.lock.json`).
- Why urgent: `11.0.0` is under CVE-2026-128145 / GHSA-jhxf-6qff-p2jg
  (high severity); every other open PR on `dev` fails restore with NU1903
  (Warning As Error) while this one fixes it. Merging this PR first unblocks
  the restore of the remaining Dependabot PRs (858, 859, 860, 861, 862, 863, 865).
- No source changes in this PR. No analyzer-pin changes (no pin constant
  covers System.Text.Json; verified by grep in `test_analyzer_config.py`).

## Preconditions

1. Worktree at `.specify/queue/worktrees/pr864-stj`, detached head `75e7a26`.
2. PR base is `dev` at `3b6b921`.
3. Game assemblies for local restore: `GamePath=/home/luis/stardew-assemblies`.

## Steps and expected results

1. **Locked-mode restore (local)**
   Run: `GamePath=/home/luis/stardew-assemblies dotnet restore --locked-mode`
   Expected: restore succeeds; csproj pin and lock file agree on `11.0.1`;
   no NU1903 for System.Text.Json.

2. **Quality-gate static suite subset (local)**
   Run: `PYTHONPATH=scripts/quality-gate python3 -m pytest scripts/quality-gate/tests/test_analyzer_config.py -q`
   Expected: all pass (confirms no pin contract covers this bump).

3. **Remote required checks at the exact head**
   `gh pr checks 864` at head `75e7a26` (or at the docs-only evidence head
   pushed on top of it): `sdd-gate` and `Build and Test` SUCCESS.
   Expected: Build and Test green (full build + 2003-test suite).

4. **Remote Quality Gate at the exact head**
   `Quality Gate / static`, `/ sca`, `/ build-analysis`, `/ gate` SUCCESS
   (sca must no longer report CVE-2026-128145 for System.Text.Json).

5. **Hygiene diff (local)**
   `git diff --stat origin/dev...75e7a26` shows exactly 2 files
   (csproj + lock), no source files.

6. **Independent ACR (Anexo B)**
   Reviewer with clean context, blind to author claims; post verdict on PR.
   Expected: no deterministic blocker critical/high.
