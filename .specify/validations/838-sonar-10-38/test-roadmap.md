# Test Roadmap — PR #838: SonarAnalyzer 10.38.0.16364

## Scope

- PR: https://github.com/lfgranja/stardew-raizes-vivas/pull/838
- Change: bump `SonarAnalyzer.CSharp` from `10.37.0.15768` to `10.38.0.16364` in:
  - `LivingRoots/LivingRoots.csproj`
  - `LivingRoots.Tests/LivingRoots.Tests.csproj`
  - `LivingRoots.Verification/LivingRoots.Verification.csproj`
- Companion pin fix: `SONAR_VERSION = "10.38.0.16364"` in
  `scripts/quality-gate/tests/test_analyzer_config.py`, so
  `test_both_projects_reference_the_pinned_analyzers` asserts the version the
  csprojs actually reference. (Pre-fix failure observed in CI:
  `assert '10.38.0.16364' == '10.37.0.15768'` at `test_analyzer_config.py:87`.)
- No source, rule-configuration, or suppression changes in this PR.

## Preconditions

1. Worktree at `/home/luis/development/stardew-raizes-vivas/.specify/queue/worktrees/pr838-sonar`,
   detached head `77edd02` plus the pin-fix commit on top of it.
2. PR base is `dev` at `c5260be`.
3. Game assemblies available for local restore: `GamePath=/home/luis/stardew-assemblies`.

## Steps and expected results

1. **Pinned-version contract test (local)**
   Run: `pytest scripts/quality-gate/tests/test_analyzer_config.py`
   Expected: all tests pass; in particular
   `test_both_projects_reference_the_pinned_analyzers` passes for both
   `LivingRoots.csproj` and `LivingRoots.Tests.csproj` with SonarAnalyzer
   `10.38.0.16364` (no `'10.38.0.16364' == '10.37.0.15768'` assertion failure).

2. **Locked-mode restore (local)**
   Run: `dotnet restore --locked-mode` with `GamePath=/home/luis/stardew-assemblies`
   (e.g. `GamePath=/home/luis/stardew-assemblies dotnet restore --locked-mode`).
   Expected: restore succeeds against the locked package graph; no
   `NU1008`-style locked-mode mismatch, confirming the csproj pins and lock
   files agree on `10.38.0.16364`.

3. **Remote `sdd-gate` check at the exact head**
   Push the pin-fix commit, then confirm the `sdd-gate` workflow runs on the
   resulting PR head SHA.
   Expected: `sdd-gate` passes on that exact head.

4. **Remote Build and Test at the exact head**
   Confirm the Build and Test workflow for the same head SHA.
   Expected: Build and Test passes (restore/build/test green with
   SonarAnalyzer `10.38.0.16364`). Note: Build and Test restores without
   `--locked-mode`; the locked-mode restore that actually validates the
   lock files is `Quality Gate / build-analysis` (step 5).

5. **Remote Quality Gate / build-analysis (locked-mode) at the exact head**
   Confirm the Quality Gate/build-analysis job for the same head SHA.
   Expected: `dotnet restore --locked-mode` succeeds, proving csproj pins
   and `packages.lock.json` agree on `10.38.0.16364`.

6. **Remote Quality Gate / static analysis at the exact head**
   Confirm the Quality Gate/static workflow for the same head SHA.
   Expected: Quality Gate/static passes, including the analyzer-config
   contract test that previously failed on the stale `10.37.0.15768` pin.

7. **Diff hygiene before merge**
   Run: `git -C <worktree> diff --stat c5260be...HEAD`
   Expected: exactly 8 arquivos — os 3 `.csproj` bumpados, seus 3
   `packages.lock.json`, a linha `SONAR_VERSION` em
   `scripts/quality-gate/tests/test_analyzer_config.py`, e este roadmap
   mais `evidence.md` em `.specify/validations/838-sonar-10-38/`.

## Rollback

- Revert the pin-fix commit (and, if needed, the version-bump commits) on the
  PR branch, or close PR #838 without merging.
- No impact on `dev`: the change lives only on the PR branch; nothing is
  merged until the remote checks above pass at the exact head.
