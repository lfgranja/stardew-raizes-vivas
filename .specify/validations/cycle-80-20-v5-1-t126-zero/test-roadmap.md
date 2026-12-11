# Test Roadmap — fix flaky T126/PoorFloorAt1 (health 0.0f)

## Scope

- File: `LivingRoots.Tests/SoilHealthVisualizationTests.cs` only.
- Bug (preserved behavior declared): production behavior is CORRECT and
  unchanged — health `0f` (FR-009 neutral-dirt baseline) renders zero
  overlays (`OverlayRenderer.BuildOverlays`; T222 property already asserts
  `drawnCount == 0` for it). The two properties
  `T126_Overlays_ReportOnlyDrawableValues_NeverFabricated` and
  `RenderOverlays_ReportsOnlyDrawableValues_NeverFabricated_PoorFloorAt1`
  fed arbitrary FsCheck floats into `RenderOneDrawableValueFrame`, which
  unconditionally asserts a drawn observable exists. When FsCheck
  generates exactly `0.0f`, the frame draws nothing, the collection is
  empty, and the property falsifies — non-deterministically, depending on
  the generated sequence.
- Evidence of the bug `[EV]`: CI run 48295536748 (PR #857 Build and Test,
  2026-12-09) `T126...` Falsifiable after 9 tests, seed
  (1139427082,297708514), Original `0.0f`, assert at helper line 827;
  CI run 48765680230 (PR #866 build-analysis, 2026-12-11) `PoorFloorAt1`
  Falsifiable after 65 tests, seed (454989310,297709299), Original `0.0f`,
  collection `[]`. Locally, 12 filtered pre-fix runs passed (0.0f not
  generated in those sequences) — recorded honestly, not hidden.
- Fix: zero guard in both properties asserting genuinely that the frame
  emitted no drawn-value observable (`FrameReportsNoDrawnValue`, shared
  frame-render extraction), plus deterministic Fact
  `T126_ZeroHealth_RendersNoDrawnOverlayValue` pinning the 0-case.
  Non-zero and non-finite paths unchanged. No production code touched.

## Preconditions

1. Worktree `.specify/queue/worktrees/t126-fix`, branch
   `fix/t126-zero-saude-flaky` off `origin/dev@a2607af`.
2. `GamePath=/home/luis/stardew-assemblies`.

## Steps and expected results

1. **Build Release (local)**: `dotnet build LivingRoots.Tests -c Release -m:1`
   Expected: 0 errors (pre-existing transitive warnings only).
2. **Targeted properties + regression Fact (local, 3 runs)**:
   filter `T126_Overlays...|PoorFloorAt1|T126_ZeroHealth...`
   Expected: 3/3 pass each run (Fact deterministically exercises the
   0-case the properties cover probabilistically).
3. **Full class (local)**: filter `SoilHealthVisualizationTests`
   Expected: all pass.
4. **Format**: `dotnet format --verify-no-changes --include <file>` RC=0.
5. **Remote at exact head**: `sdd-gate` + `Build and Test` SUCCESS;
   Quality Gate (`static`/`sca`/`build-analysis`/`gate`) SUCCESS — the
   build-analysis job is the one that falsified on PR #866.
6. **Independent ACR**: clean-context reviewer blind to author claims.
