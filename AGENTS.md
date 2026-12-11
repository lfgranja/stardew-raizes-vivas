# Repository Guidelines

## Project Overview

**Living Roots** (`lfgranja.LivingRoots`, Stardew Valley 1.6 / SMAPI 4.x, `manifest.json`: `MinimumApiVersion` 4.4.0, `MinimumGameVersion` 1.6.14) is an agroecological expansion: per-tile **soil health** (0–100), craftable **compost**, a multi-day **composting bin**, **mulch**, seasonal decay, a Joja **agrochemical** tradeoff, and open-pollinated **crioulo/heirloom** seeds with saved-seed-per-harvest. Soil health drives harvest quality and crop growth through Harmony seams.

Multiplayer is first-class: farm state is **host-authoritative** and farm-scoped; single-player is the degenerate case. Domain vocabulary is deliberate: `SoilHealth`, `Compost`, `LivingSoil`, `HeirloomSeed`, `CompanionPlanting`.

Two facts drive most logic:
- **Unknown soil is `float.NaN`, not 0.** A real 0 is a measured "Poor" reading. Sparse caches omit default/0 entries on save; `TryGetSoilHealth` returns false for absent tiles, while `GetSoilHealth` returns NaN for absent and `0f` for an *invalid* tile query (`SoilHealthService.cs`). Never collapse unknown to zero except at explicit producer baselines: compost NaN→0, agrochemical/heirloom NaN→100 (`HeirloomSoilMath.ResolveBaseline`).
- **Health bands are half-open**: Poor `[0,31)`, Moderate `[31,71)`, Healthy `[71,100]`; NaN/Inf → Unknown (`Domain/Visualization/HealthCategory.cs`, edges `ModConstants.PoorModerateBandEdge=31f` / `ModerateHealthyBandEdge=71f` in `Constants.cs`). Older 0–10 / 34–67 / 30–70 / `[67,100]` docs are superseded.

## Architecture & Data Flow

Strict layering:

| Layer | Rule |
|---|---|
| `LivingRoots/Domain/` | Framework-free contracts + pure rules. No `using StardewModdingAPI` or `using StardewValley` anywhere; fully-qualified `StardewValley.Item`/`GameLocation`/`Farmer` references in contracts are permitted (the *usings* are what `Architecture/DomainLayeringTests.cs` forbids). Nested `Domain/AGENTS.md` forbids SMAPI. Its header and `DomainLayeringTests.cs` header are outdated (they list 3 already-migrated files as violators; `grep "using Stardew" LivingRoots/Domain/` is empty today so the test is green — update headers when touching them). `Domain/Visualization/AGENTS.md` still says Healthy `[67,100]` — wrong, code is `[71,100]`. |
| `LivingRoots/Services/` | Application implementations + SMAPI persistence and providers. Nested `Services/AGENTS.md` documents local rules. |
| `LivingRoots/Controllers/ModController.cs` | All SMAPI event handlers, `_state` machine, host locks, MP sync, input/rendering. |
| `LivingRoots/ModEntry.cs` | **Sole composition root**; only production site of `new ModController(...)` in `WireCompositionRoot`. `Entry` swallows wiring failures — missing services degrade fail-closed, not crash. |

- **DI / fail-closed**: constructor injection via C# primary constructors. Required deps use `?? throw new ArgumentNullException(...)`; optional deps fail closed (compost/agrochemical/bin refuse with a conflict translation key when lock/service missing). Never `?? new` a second lock registry — one `HostAtomicLockService` is created in `WireCompositionRoot` and passed everywhere.
- **Right-click flow** (`ModController.OnButtonPressed`): held item always from the single `IPlayerProvider.CurrentItem` → `TryApplyCompostWithLock` / `TryApplyAgrochemicalWithLock` / `TryInteractWithBin` (mulch: `MulchApplicationService.TryApplyMulch`; bin placement/dislodge) → host-only gate where relevant → acquire per-tile `IHostAtomicLockService` lock → service call → `finally ReleaseLock` → host-only `BroadcastSoilHealthSnapshotIfHost()`. Refusals are translation keys localized via `TranslateRefusalMessage` then shown with `Game1.showRedMessage`. Bin: `Empty+item → AddWaste+Stack--`; `Ready → CollectCompost`.
- **Persistence**: `SoilHealthService.SetSoilHealth` mutates the cache under `_lock`, then snapshots and leaves the lock before logging, `OnTileHealthChanged` (→ `visualizationService.InvalidateCache()`), and I/O. `IModDataService.SaveData` (`ModDataService`) writes `data/{sanitized}.json` via SMAPI's `WriteJsonFile`; keys (`soil_health_data_{saveId}`, `composting_bins_{saveId}`, `mulch_state_{saveId}`) go through domain path-validation adapters. Same snapshot-then-IO pattern in `CompostingBinService` and `MulchApplicationService` (the latter builds save state inside its lock, but does no I/O there). Sparse-drop rule: near-zero values are dropped on save/load; explicit `0f` is kept at runtime but dropped on save.
- **Day lifecycle** (host): `SaveLoaded → LoadData` (soil + bin + viz resume); `DayStarted → bin.ProcessDayStart + soilDecay.ProcessDayStart → broadcast`; `DayEnding → ApplySoilGrowthModifier` (idempotent per location/day); `Saving → pause viz + SaveData`; `Saved → resume rendering`.
- **Multiplayer**: host broadcasts a `SoilHealthSync` snapshot on `DayStarted`, after successful compost, and after heirloom writes. `SoilHealthSync.Apply` (`Domain/SoilHealthSync.cs`) rejects other save IDs ("host wins, never across saves"); farmhands never mutate shared soil locally. Farmhand heirloom plant/harvest requests (`HeirloomPlantBonusRequest`/`HeirloomHarvestBonusRequest`) go through `HandleHeirloomBonusRequest` (validated: farm/Greenhouse, HoeDirt, crop seed id; deduped cap 256, cleared wholesale on overflow; host-locked; pure `HeirloomSoilMath`).
- **Two distinct locks — do not conflate**: the `_state` bit-flag guard (`EventsRegistered=1 … OnDayStarted=128`, `Volatile.Read` / `Interlocked.CompareExchange/Or/And`) protects controller registration/dispatch/disposal state; `IHostAtomicLockService` is a gameplay per-tile/per-machine first-wins lock (same-farmer reentrant, other farmer refused, released by holder only). Only intentional `unchecked(...)` is the flag-clear in `ModController`.
- **Harmony seams**: `HarvestPatches` (`Crop.harvest`, prefix+postfix via `Initialize`/`InitializeHeirloomRules`) and `HeirloomPatches` (`HoeDirt.plant` postfix), wired by `Initialize(...)` from the composition root (`RegisterHarmonyPatch`). Patch bodies always try/catch and log via `PatchTraceLog` (exception type + HResult only); they never throw into the game. Asset edits (recipes/items/crops/shops/machines) go through `ModEntry.OnAssetRequested`; textures via `e.LoadFromModFile` — no Content Patcher dependency.
- **Error/async patterns**: log a generic Error/Warn line plus a Trace line carrying only `ex.GetType().FullName` and `HResult` (`0x{X8}`); never log raw exception messages, stack traces, or full paths. No `.Result`/`.Wait()` in mod source is guarded by `ConcurrencyInvariantsTests.ModController_NoResultOrWaitInSource` (`LivingRoots.Tests/ConcurrencyInvariantsTests.cs`), which scans only `LivingRoots/Controllers/ModController.cs` for `.Result` and `.Wait()` and does not check `async`; `TaskAwaitingTest` demonstrates observed/unobserved task exceptions, not a source scan. Keep `lock` bodies short and do I/O, logging, and callbacks outside them.

```mermaid
flowchart LR
  SMAPI --> ModEntry[ModEntry.WireCompositionRoot]
  ModEntry --> ModController
  ModEntry --> Services[SoilHealth / Bin / Compost / Mulch / Agrochem]
  ModEntry --> Harmony[Harvest + Heirloom patches]
  ModController -->|host only| Broadcast[SoilHealthSync snapshot]
  Broadcast --> FarmhandApply[SoilHealthSync.Apply]
  Farmhand -->|heirloom request| ModController
```

## Key Directories

| Path | Purpose |
|---|---|
| `LivingRoots/` | Mod source: `ModEntry.cs`, `Constants.cs` (class `ModConstants`), `Controllers/`, `Domain/` (contracts at root + `Interfaces/`, `Models/`, `Services/`, `Visualization/`), `Services/` (+ `Visualization/` renderers), `Patches/`, `i18n/`, `manifest.json`. Not everything is in a subfolder — check the root first. Nested `AGENTS.md` files exist in `LivingRoots/`, `Domain/`, `Services/`, `Controllers/` — some event/file lists drift from code; code is truth. |
| `LivingRoots.Tests/` | xUnit tests: root files plus `Invariants/`, `Architecture/`, `Verification/`, `HarvestQuality/`, `Fixtures/`, `Stubs/`. The only project with a test SDK. |
| `LivingRoots.Verification/`, `LivingRoots.Verification.Runner/` | Dev/CI-only in-game mod and headless CLI; reach production only via `ILivingRootsModApi` (`LivingRootsModApi.Bind*`). Build-only, no test SDK; their tests live in `LivingRoots.Tests/Verification/`. |
| `scripts/` | `tests/` (bash smoke suite), `lib/` (runner libs: `evidence.sh`, `signals.sh`, `promotion.sh`, `verdict.sh`), `quality-gate/` (Python gate), `ci/` (`sdd-gate.py`, `aggregate-gate.sh`, `i18n-parity-check.py`), `release-gate.sh`, `verify-scenario.sh`, `check-protected-paths.sh`. |
| `specs/`, `.specify/` | Feature specs `NNN-slug/` and SDD tooling, constitution (`memory/constitution.md`), assessments, validations, releases, leases (`queue/concurrency.jsonl`), state (`memory/STATE.md`). |
| `docs/` | `quality-gate.md`, verification playbooks (`human-verification-playbook.md`), `VERIFICATION_PROTOCOL.md` (repo root), governance manifests/zones, ADRs. |
| `.archify/*/` | Generated diagrams — never hand-edit HTML; regenerate with `archify finalize`. |

## Development Commands

```bash
# Build (GamePath must hold game assemblies; -m:1 limits MSBuild parallelism, not xUnit)
GamePath=/home/luis/stardew-assemblies dotnet build Stardew-LivingRoots.sln --configuration Release -m:1

# Test (only LivingRoots.Tests has a test SDK)
GamePath=/home/luis/stardew-assemblies dotnet test Stardew-LivingRoots.sln --configuration Release -m:1
GamePath=/home/luis/stardew-assemblies dotnet test Stardew-LivingRoots.sln -c Release --filter "FullyQualifiedName~SoilHealthServiceTests"

# Format / restore
dotnet format Stardew-LivingRoots.sln --verify-no-changes
dotnet restore --locked-mode   # hard gate in release-gate/code-style/quality-gate; build_and_test.yml uses plain restore

# Launch-free smoke (integration is opt-out: unset SMOKE_SKIP_INTEGRATION may attempt a real launch)
SMOKE_SKIP_INTEGRATION=1 scripts/tests/run-all.sh
scripts/tests/run-all.sh test-cli.sh          # one smoke file; RUN_ALL_FILE_TIMEOUT_SECS overrides per-file deadline (default 2700)

# Authoritative local release gate (7 steps; exits 3 dirty, 4 missing GamePath, 11–17 step failures, 64 usage)
GamePath=/home/luis/stardew-assemblies scripts/release-gate.sh          # --allow-dirty for diagnostics

# Cheap governance / quality checks
python3 scripts/ci/sdd-gate.py
bash scripts/ci/aggregate-gate.sh
PYTHONPATH=scripts/quality-gate python -m pytest scripts/quality-gate/tests -q
./scripts/verify-scenario.sh --check-docs     # release-gate step 6 (exit 16; drift=21, marker error=14)
./scripts/check-protected-paths.sh            # release-gate step 7 (secret/game-assembly tracking guard)

# Real SMAPI Gate 3 (human/owner-only for E attestation)
./scripts/verify-scenario.sh --scenario specs/004-playable-compost-loop/scenarios/compost-growth-hardening.scenario.json \
  --no-acquire --game-path "$HOME/.local/share/Steam/steamapps/common/Stardew Valley" --skip-build

# PR verification
gh pr checks <n> --watch --interval 30
```

`STARDEW_GAME_PATH` overrides the bundle path **only in the shell scripts** (`scripts/release-gate.sh`, `scripts/verify-scenario.sh`, `scripts/lib/preflight.sh`: `GAME_PATH="${GamePath:-${STARDEW_GAME_PATH:-}}"`, runner precedence `RUNNER_GAME_PATH → STARDEW_GAME_PATH`); direct `dotnet build|test` commands take the MSBuild property `GamePath=...` (csproj default is host-specific). `/home/luis/stardew-assemblies` is the known local bundle. `-m:1` exists because a swap-exhausted host hit `SIGABRT`/`MSB4166` on parallel Release builds; `release-gate.sh` also uses `--disable-build-servers`. Lefthook gotcha: pre-push runs a bare `dotnet test` (no `GamePath`/config).

## Code Conventions & Common Patterns

- **Style**: 4-space indent, LF, UTF-8, final newline; `dotnet_sort_system_directives_first=true`. **No expression-bodied methods/constructors** — convention set at `:silent` severity in `.editorconfig` (`csharp_style_expression_bodied_methods = false:silent`); it is *not* analyzer/format-enforced, so don't claim a gate enforces it. No `max_line_length` is configured — don't invent one.
- **Analyzers**: `TreatWarningsAsErrors`, `EnforceCodeStyleInBuild`, `AnalysisLevel=6.0-recommended` (deliberately pinned, not `latest`) via `Directory.Build.props`. Suppressions require a rule ID + documented reason (`#pragma warning disable S1144/CS9113/…` with comment); blanket `NoWarn`, `nosemgrep`, `.semgrepignore`, and root-level severity `none` are forbidden. No `NoWarn` exists in any csproj/props. `.trivyignore` is a narrow expiring `CVE-…` register with `Owner:`/`Justification:`/`Expiry:` (currently CVE-2017-11770, CVE-2018-8292, expiry 2027-02-28).
- **Naming**: one subject per file, `{Subject}Tests.cs`; test methods `Method_Scenario_ExpectedResult` (e.g. `SetSoilHealth_ForAnyFloatValue_ObservedHealthWithinBounds`, `Decide_NaN_ReturnsUnknown`). Spec/task numbers in doc comments (`T118`, `FR-009/A8`), not test names. No hard-coded magic numbers — tunables/IDs/keys/bands live in `ModConstants` (`LivingRoots/Constants.cs`). Changing heirloom/agrochemical magnitudes means syncing `Constants.cs` + all three locales + hardcoded English fallbacks (`ModEntry`/`ModController.TranslateAgrochemicalMessage`) + tests.
- **i18n parity**: every player-facing string ships in `default`, `en`, `pt`; tests (`HeirloomI18nTests`, `AgrochemicalContentParityTests`) and `scripts/ci/i18n-parity-check.py` assert identical key sets. Refusal keys live in `Constants.cs`, values in `i18n/*.json` — **exception**: mulch message keys are hardcoded literals in `MulchApplicationService.cs`.
- **State**: sparse cache, NaN = unknown (see Project Overview). Snapshot under lock, then I/O/logging/callbacks outside the lock. Event handlers are stored in fields so `Dispose`/`UnregisterEvents` detaches the exact delegate — no anonymous/method-group subscriptions that leak.
- **Concurrency**: `Interlocked`/`Volatile` for `_state`; `lock` for caches/dedupe maps; first-wins per-tile locks.
- **Git / governance**: commit with targeted `git add <file> && git commit -m "feat/fix/docs: <summary> — <file> — <why>"`. **Never `git add -A`** (repo root is full of gitignored artifacts); the `after_analyze` hook commits everything staged — check `git diff --cached --stat` first. Never force-push, enable auto-merge, simulate approval, tag/release, or hand-edit `GATE3:BEGIN`/`END` blocks (runner-maintained by `promotion.sh`). Append-only history: `STATE.md`, `specs/024-pilha-escalonamentos-nivel5/registry/escalations.yaml`, `docs/PROGRESSO.md` (never delete records; escalations advance `triado → resolvido/fechado/escalado-swe`). Claim paths in `.specify/queue/concurrency.jsonl` (`ts`, `session_id`, `branch`, `worktree`, `paths_claimed[]`, `status`, heartbeat) before editing. `sdd-gate` also requires every numbered `specs/<NNN-slug>/spec.md` to have `.specify/validations/<slug>/validate.md` (containing `approved|aprovado|pass`) **and** `.specify/releases/<slug>/release.md`.
- **External writing**: PR bodies/comments and escalations must be didactic, with explicit URLs and `[EV]` (verified live) / `[NV]` (not verified) / `[INF]` (inference) labels; remote/CI claims stay `[NV]` unless checked live. Never paste credentials.
- **Doc drift warning**: nested `AGENTS.md` files (`Domain/`, `Services/`, `Controllers/`) contain outdated claims — `Domain/Visualization/AGENTS.md` says Healthy `[67,100]` (code is `[71,100]`); `Services/AGENTS.md` says viz config is per-save (it is global); `Controllers/AGENTS.md` says all handlers use `ExecuteWithConcurrencyGuard` (only `OnSaveLoaded`/`OnSaving` do). Code is truth.

## Important Files

| Path | Role |
|---|---|
| `LivingRoots/ModEntry.cs` | Entry point, composition root (`WireCompositionRoot`), asset edits, Harmony setup, `GetApi` (stable `LivingRootsModApi`), disposal. |
| `LivingRoots/Constants.cs` | `ModConstants` — tunables, IDs, i18n keys, band edges, MP message types. |
| `LivingRoots/manifest.json` | SMAPI manifest (`lfgranja.LivingRoots`, MinApi 4.4.0, MinGame 1.6.14). |
| `LivingRoots/Controllers/ModController.cs` | Event orchestration, `_state`, host locks, MP sync, input/rendering, console command `lr_version`. Consult `docs/governance/brownfield-zones.md` before changing (red zone). |
| `LivingRoots/Services/{SoilHealthService,ModDataService}.cs` | Soil cache + sparse persistence; JSON persistence + path sanitization (`SaveData` rethrows, `LoadData` returns null). |
| `LivingRoots/Services/{CompostingBinService,CompostApplicationService,MulchApplicationService,AgrochemicalApplicationService,HostAtomicLockService}.cs` | Bin lifecycle (`Empty→Processing→Ready`), application services, single shared tile-lock registry. |
| `LivingRoots/Domain/{SoilHealthSync,HeirloomIdentity}.cs`, `Domain/Services/{HeirloomSoilMath,HarvestQualityService}.cs`, `Domain/Visualization/HealthCategory.cs` | Pure MP envelope/rules, crioulo identity/write math, harvest-tier decisions, category classification. |
| `LivingRoots/Patches/{HarvestPatches,HeirloomPatches,PatchTraceLog}.cs` | Harmony seams + never-throw trace logging. |
| `LivingRoots/i18n/{default,en,pt}.json` | Localized player strings (identical key sets enforced). |
| `Directory.Build.props`, `.editorconfig`, `Stardew-LivingRoots.sln` | Analyzer policy, formatting, solution (4 projects). |
| `LivingRoots/LivingRoots.csproj`, `LivingRoots.Tests/LivingRoots.Tests.csproj` | GamePath/ModBuildConfig; net6 mod vs net10 test stack. Tests embed `../README.md` as a resource — README edits can break `ModEntryTests`. |
| `dotnet-tools.json` (repo root, not `.config/`) | Pins `dotnet-reportgenerator-globaltool` 5.5.12. |
| `scripts/release-gate.sh`, `scripts/ci/aggregate-gate.sh` | 7-step local gate (exit 11–17 per step); 4-step no-toolchain CI aggregate (`sdd-gate`, exits 11–14). |
| `.specify/memory/STATE.md`, `.specify/memory/constitution.md` | Durable resume state + non-negotiable principles (DDD, multiplayer-first, TDD). Don't "fix" blockers listed in STATE. |
| `.specify/queue/concurrency.jsonl`, `specs/024-pilha-escalonamentos-nivel5/registry/escalations.yaml` | Path leases; SWE escalation queue. |
| `VERIFICATION_PROTOCOL.md`, `docs/human-verification-playbook.md`, `docs/quality-gate.md`, `docs/governance/brownfield-zones.md` | Gate 3 protocol, human attestation flow, trust boundaries, red/yellow/green change zones. Read before touching verification or red-zone code. |

## Runtime/Tooling Preferences

- **.NET**: no `global.json`; CI pins SDK **10.0.x** for build/test/format (6.0.x only in `verify-scenario`/`dependency-check` workflows), target frameworks: mod + verification mod `net6.0` (SMAPI boundary — **cannot be retargeted**), tests + verification runner `net10.0`. `LangVersion=latest` and `CheckForOverflowUnderflow=true` on mod/verification/runner — **not** set on `LivingRoots.Tests` (unset). `RollForward=Major`.
- **Game assemblies**: private release `lfgranja/stardew-raizes-vivas-builddeps` (`gamepath-v1` / `gamepath.zip`), downloaded with `BUILDDEPS_TOKEN` (Actions **and** Dependabot secret; built-in `GITHUB_TOKEN` cannot reach it) into `.gamepath/`. A check failing with `::error::BUILDDEPS_TOKEN is not set` is **provisioning, not a source regression** — never paint or relax a check. `verify-scenario.yml` intentionally downgrades this to a warning + `continue-on-error`.
- **NuGet**: `dotnet` CLI, default feeds, no central package management; `packages.lock.json` + `dotnet restore --locked-mode` are hard gates in `release-gate.sh`/`code-style.yml`/`quality-gate.yml` — but `build_and_test.yml` uses plain restore and `LivingRoots.Verification.Runner` has **no lock file**. Key pins: ModBuildConfig 4.4.0, SonarAnalyzer.CSharp 10.38.0.16364, NetAnalyzers 11.0.101, xUnit 2.9.2, Moq 4.20.72, FsCheck 2.16.6, coverlet 10.1.1, Test SDK 18.13.0, STJ 11.0.1, Immutable 11.0.1, JsonSchema.Net 9.7.1 (runner only). `Microsoft.Coyote` 1.7.11 is package-only/unused — do not model concurrency tests on `CoyoteSchedulingTests`.
- **Python / tools**: `python3` 3.12 gate scripts with `PYTHONPATH=scripts/quality-gate` (`pytest==9.2.0`, `hypothesis==6.170.13`, `PyYAML==6.0.3`); `semgrep==1.182.1` (`requirements-ci.txt`); local tools via `dotnet tool restore` from root `dotnet-tools.json`; `npx --yes jscpd@5.4.2` is the duplication gate. Baselines `.coverage-baseline` / `.jscpd-baseline.json` ratchet only upward via `ratchet-coverage`/`ratchet-duplication`.
- **CI / merge**: GitHub Actions, CLI `gh`. `dev` requires `sdd-gate` + `Build and Test`, `strict:true`, 0 reviews, `enforce_admins:true`; `main` requires `sdd-gate` + 1 distinct approver, `strict:true`, signatures, and currently `enforce_admins:false` (owner decision `GOV-ADMIN-BYPASS`). Never promote the format-only `Check Formatting` job to a required check. Green `sdd-gate` alone does **not** prove build/test/format. CI divergence: `build_and_test.yml` restores unlocked, builds without `-m:1`, and collects opencover with no coverage gate; `quality-gate.yml` `build-analysis` (locked restore, `coverlet.runsettings`) is what enforces the coverage baseline, and its `gate` job aggregates `static|sca|build-analysis` only.
- **Deploy gap**: `.github/workflows/release.yml` triggers only on tags `v*.*.*` with `vars.BUILDDEPS_ENABLED == 'true'` and creates a **draft** release; merging `main` does **not** deploy. Promotion/deploy/tag are human-only.
- **Surface**: CLI/headless — no product UI. Evidence is terminal output plus `gh` rollup. Never fabricate a screenshot.

## Testing & QA

- **Frameworks**: xUnit 2.9.2 (runner 4.0.2) with global `using Xunit;` (`LivingRoots.Tests/Usings.cs` — FsCheck/Moq must be imported explicitly), Moq 4.20.72, FsCheck/FsCheck.Xunit 2.16.6 (`[Property(MaxTest=100)]`; 50 for expensive visualization loops, 200 for cheap category mapping), coverlet 10.1.1 (cobertura), `LivingRoots.Tests` is `net10.0` referencing the net6 mod + both verification projects. No `xunit.runner.json`; the only test category is `Category=Integration` (8 methods in `ModControllerTests`).
- **Global state — no reset**: xUnit parallelism is disabled assembly-wide (`AssemblyInfo.cs`: `DisableTestParallelization=true`) because tests install process-global `Game1` statics. `GameStateFixture.Install()` (lock-guarded, idempotent, **no teardown/reset**) sets `Game1.content`/`objectData`/`sounds`/`game1` (via `RuntimeHelpers.GetUninitializedObject`) and seeds `LocationContexts` by reflection. Call it in the constructor of any test touching `HoeDirt`, `GameLocation`, `Item` pipelines, or anything reading `Game1.*`; a missing fixture fails inside game code, not the code under test, and mutations leak to later classes. Don't construct real `Farmer` or use the `ItemRegistry`-resolving `Object` ctor — use `ItemFactory`, `RecordingPlayerInventory`, `PlayerProviderStub`, `SaveIdProviderFixture`, `Stubs/TimeProviderStub` (never wall clock/RNG; deterministic rolls as in `ExtraHarvestStatisticalTests`, `Task.WhenAny(..., Task.Delay(...))` timeouts for concurrency).
- **Categories/families**: unit (Moq + `Stubs/`), integration/contract, architecture/governance source-scanning (`Architecture/DomainLayeringTests.cs`, `ConstitutionGovernanceTests.cs`, `ProductionSourceGuardTests.cs`, `ExceptionSanitizationTests.cs` — no `.StackTrace` in sources), property-based invariants (`Invariants/`, bounds derived from `ModConstants`), concurrency/multiplayer parity, i18n parity, and headless verification (`Verification/`; `VerificationPipelineTests.cs` at root is *not* runner tests — it is SC-008 rollback). **Source-scanning guards are fragile**: they pin private names (`ExecuteWithConcurrencyGuard`, `_state` flag `1<<7` in `ConcurrencyInvariantsTests`, which silently returns — vacuous green — if the source path is missing), file paths, literal bans, and README text; update the guard in the same change, never delete it. Only skipped tests in the suite: 4 deferred facts in `Invariants/T114_T126_RedPhaseTests.cs`.
- **Property-test rules**: never take raw `float`/`int` parameters for numeric domains (FsCheck's default float arbitrary emits Min/Max/NaN and false-fails) — use `FsCheckFixture` generators (`AnySoilHealthValue()`, `HealthValues()`, …) after `Arb.Register` via `FsCheckFixture.Register()`; build a **fresh service graph inside each property case** (shared services leak day-start guards/caches across cases).
- **Adding tests**: only when they catch a plausible consumer-visible bug; deterministic, isolated, full-suite-safe. A test package change requires regenerating `packages.lock.json`. Avoid tautologies and source-text assertions unless the test is explicitly a governance/architecture guard.
- **Coverage**: `.coverage-baseline` (lines=76.9, branches=67.6) and `.jscpd-baseline.json` (0% duplication) ratchet only in the improving direction (epsilon 0.05pp). `coverlet.runsettings` forces cobertura and **excludes** verification projects, `ModController`, `ModDataService`, `HarvestPatches`, and other hard-to-test classes — the baseline does not measure them. Measure exactly as CI does (the prose command in `docs/quality-gate.md` omits `--settings` and will not match the baseline):

```bash
GamePath=/home/luis/stardew-assemblies dotnet test Stardew-LivingRoots.sln -c Release --no-build \
  --collect:"XPlat Code Coverage" --settings coverlet.runsettings --results-directory ./coverage
dotnet tool restore
dotnet reportgenerator -reports:'**/coverage.cobertura.xml' -targetdir:coverage-report -reporttypes:'JsonSummary;TextSummary'
PYTHONPATH=scripts/quality-gate python -m quality_gate coverage --summary coverage-report/Summary.json --baseline .coverage-baseline
```

- **Gate 3 discipline**: a real SMAPI session requires three independent signals — `soilHealthStateDelta`, `cropPhaseDelta`, `smapiLog` (schema v4 may declare 2, but `soilHealthStateDelta` + `smapiLog` are always required and omitting `cropPhaseDelta` needs an honest not-applicable reason). Runner writes only `partial` or `machine-pass`; `partial` (missing signal) → exit 19, `FAIL` → 18, `TIMEOUT` → 4, usage → 14, policy → 21. `promotion.sh` alone yields `machine-pass` (host run, clean non-flaky pass, three agreeing signals, honesty ≥ `R`); `verified` is a human-only E attestation ("atested-by: \<nome\> (human)") recorded in an evidence file — **gotcha**: `verify-scenario.sh --check-docs` (`promotion_check_docs`) rejects a `Status: verified` GATE3 block in root docs with exit 21, so never hand-edit markers to claim it. Farmhand/split-screen runs are never `machine-pass`-eligible. Never claim "verified by build / N passed".
- **CI trust boundary**: `sdd-gate` (`aggregate-gate.sh`: sdd chain + policy drift `check_policy_drift.py` + protected paths + `--check-docs`) runs with no .NET toolchain and no secrets (exits 11–14); `build_and_test.yml` and `release.yml` are gated on `BUILDDEPS_ENABLED` + token; `verify-scenario.yml` is `continue-on-error` best-effort. A red check saying `BUILDDEPS_TOKEN is not set` is provisioning; a red `Build and Test` after restore is a source regression.
- **ModController event map** (all subscriptions in `ModController.cs`): `GameLaunched` (:1049), `SaveLoaded` (:1091), `Saving` (:1132), `Saved` (:1192), `DayStarted` (:1961), `DayEnding` (:2004), `ObjectListChanged` (:2112), `ButtonPressed` left/right (:2154), `ButtonReleased` (:1818), `UpdateTicked` (:1656), `MenuChanged` (:1702), `RenderedWorld` (:1207), `Rendered` (:1763), `ModMessageReceived` (:3374). Not all use `ExecuteWithConcurrencyGuard` — only `OnSaveLoaded`/`OnSaving`.
- **Services catalog**: `SoilHealthService` (sparse cache, NaN unknown, DoS limits, load-abort protection); `ModDataService` (JSON persistence, rethrows on save, soft-fail on load); `CompostingBinService` (Empty→Processing→Ready, progress preservation, per-location lock); `CompostApplicationService` (NaN baseline→0, +RestorationAmount); `MulchApplicationService` (sparse cache, 7-day tick, MulchVersion for render cache); `AgrochemicalApplicationService` (pure compute, clamps penalty, reports commit); `SoilDecayService` (host day-start decay, greenhouse exempt, seasonal multiplier, mulch tick); `HostAtomicLockService` (shared registry, first-wins, reentrant, holder-only release); `LivingRootsModApi` (stable API 1.0.0, lock-guarded bindings); `PlayerProvider`/`PlayerInventory`/`FarmerInventoryAdapter`; `TimeProvider`/`SeasonProvider`/`LocationProvider`; `HarvestInventoryDelta` (vanilla harvest diff); `HeirloomSeedSaveService` (deterministic grant); `ProgressCarryingBinItem` (stack-size enforcement); `HudNotifier`.
- **Domain rules**: `HarvestQualityService` (forage/fibre/Qi out of scope; NaN→Unknown; Poor→quality 0; Moderate; Healthy→+boost); `OrganicWasteValidator` (exclusion overrides, then compostable_item or matching category tags); `SeasonalDecayMultiplier` (Spring 0.5, Summer 1.5, Fall 0.5, Winter 0.0); `HeirloomSoilMath` (NaN→100, Plant +2, Harvest +1 only when Healthy≥71, clamp [0,100]); `GreenhouseLocationRule` (substring match, shared by placement/compost); `HealthCategory` (classifier with clamping, non-finite→Unknown); `SoilHealthSync` (pure snapshot build/apply, save-id equality gate); `HeirloomIdentity` (qualified/unqualified id + context-tag predicates); `PathValidationService`/`ReservedNameHandler`/`UnicodeNormalizationService`/`FileNameSanitizationService`/`ModLogic` (layered filename/path hardening).
- **Visualization**: `VisualizationService` (per-frame orchestration, `PerScreen<T>` state, pause/resume, cursor tile); `OverlayRenderer` (viewport culling, 1-tile margin, per-screen cache keyed on viewport/bounds/health gen/palette gen/config/unknown color/location/mulch version, degradation threshold 1000/recovery 980); `TooltipRenderer` (50ms debounce); `HoeFeedbackRenderer` (300ms flash + 1000ms floating text); `ColorInterpolationService` (cached health→color, half-open categories); `VisualizationConfigurationService` (global config key `visualization_config_modfolder`, saveId validated but not used in key); `VisualizationTextures`, `FeedbackSpriteFactory`, `HarvestFeedbackTextures`, `ScreenPositionDerivation`, `AccessibilityNotifierImpl`.
- **ModController gotchas**: `OnDayStarted` uses injected `IsMainPlayerCheck`; `OnDayEnding` uses static `Context.IsMainPlayer` directly. Greenhouse handling is not uniform: `SoilDecayService` returns early for literal `"Greenhouse"` (mulch ticking skipped there); placement/compost accept greenhouse-like names via substring; agrochemical eligibility in controller only accepts literal `"Greenhouse"` or `IsFarm`. `ExecuteWithConcurrencyGuard` is not applied to all handlers despite nested Controllers/AGENTS rule. Visualization config is global, not per-save. `OnDayStarted` uses injected `IsMainPlayerCheck`; `OnDayEnding` uses static `Context.IsMainPlayer` directly.
- **Notable discrepancies between docs and code** (see `Domain/Visualization/AGENTS.md` Healthy `[67,100]` vs code `[71,100]`; `Services/AGENTS.md` viz config per-save vs global; `Controllers/AGENTS.md` all handlers use guard vs only two do). Code is truth.
