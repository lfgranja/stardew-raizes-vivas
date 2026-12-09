# Repository Guidelines

## Project Overview

**Living Roots** (`lfgranja.LivingRoots`) is a Stardew Valley 1.6 / SMAPI 4.x mod: an agroecological expansion adding per-tile **soil health** (0–100), craftable **compost**, a multi-day **composting bin**, **mulch**, seasonal decay, a Joja **agrochemical** tradeoff, and open-pollinated **crioulo/heirloom** seeds with saved-seed-per-harvest. Soil health drives harvest quality and crop growth through Harmony seams.

Multiplayer is first-class: farm state is **host-authoritative** and farm-scoped; single-player is the degenerate case. Domain vocabulary is deliberate: `SoilHealth`, `Compost`, `LivingSoil`, `HeirloomSeed`, `CompanionPlanting`.

Two facts that drive most logic:
- **Unknown soil is `float.NaN`, not 0.** A real 0 is a measured "Poor" reading. Sparse caches omit default/0 entries; `TryGetSoilHealth` returns false for absent tiles.
- **Health bands are half-open**: Poor `[0,31)`, Moderate `[31,71)`, Healthy `[71,100]`; NaN/Inf → Unknown. Older 0–10 / 34–67 / 30–70 docs are superseded.

## Architecture & Data Flow

Strict layering:

| Layer | Rule |
|---|---|
| `LivingRoots/Domain/` | Framework-free contracts + pure rules. No `using StardewModdingAPI` anywhere. Nested `Domain/AGENTS.md` forbids SMAPI; `Architecture/DomainLayeringTests.cs` is stricter (forbids both `StardewModdingAPI` and `StardewValley` usings). Its header is outdated (lists 3 already-migrated files); `grep "using Stardew" LivingRoots/Domain/` is empty today, so the test is green — update the header when touching it. |
| `LivingRoots/Services/` | Application implementations + SMAPI persistence and providers. Nested `Services/AGENTS.md` documents local rules. |
| `LivingRoots/Controllers/ModController.cs` | All SMAPI event handlers, `_state` machine, host locks, MP sync, input/rendering. |
| `LivingRoots/ModEntry.cs` | **Sole composition root**; only production site of `new ModController(...)` in `WireCompositionRoot`. |

- **DI / fail-closed**: constructor injection via C# primary constructors. Required deps use `?? throw new ArgumentNullException(...)`; optional deps fail closed. Never `?? new` a second lock registry — one `HostAtomicLockService` is created in `WireCompositionRoot` and passed everywhere.
- **Right-click flow**: `ModController.OnButtonPressed` → `TryApplyCompostWithLock` / `TryApplyAgrochemicalWithLock` / `TryInteractWithBin` → acquire per-tile `IHostAtomicLockService` lock → service call → `finally ReleaseLock` → host-only `BroadcastSoilHealthSnapshotIfHost()`. Refusals are translation keys localized via `TranslateRefusalMessage` then shown with `Game1.showRedMessage`. Held items always come from the single `IPlayerProvider.CurrentItem`.
- **Persistence**: `SoilHealthService.SetSoilHealth` mutates the cache under `_lock`, then snapshots and leaves the lock before logging, `OnTileHealthChanged` (→ `visualizationService.InvalidateCache()`), and I/O. `IModDataService.SaveData` writes `data/{sanitized}.json` via SMAPI's `WriteJsonFile`; keys go through domain path-validation adapters. Same snapshot-then-IO pattern in `CompostingBinService` and `MulchApplicationService`.
- **Multiplayer**: host broadcasts on `DayStarted`, after successful compost, and after heirloom writes. `SoilHealthSync.Apply` rejects other save IDs ("host wins, never across saves"); farmhands never mutate shared soil locally. Farmhand heirloom requests go through `HandleHeirloomBonusRequest` (validated, deduped cap 256, host-locked, pure `HeirloomSoilMath`).
- **Two distinct locks — do not conflate**: the `_state` bit-flag guard (`Volatile.Read` / `Interlocked.CompareExchange/Or/And`) protects controller registration/dispatch/disposal state; `IHostAtomicLockService` is a gameplay per-tile/per-machine first-wins lock (same-farmer reentrant, other farmer refused, released by holder only).
- **Harmony seams**: `HarvestPatches` (`Crop.harvest`) and `HeirloomPatches` (`HoeDirt.plant`), wired by `Initialize(...)` from the composition root. Patch bodies always try/catch and log via `PatchTraceLog` (exception type + HResult only); they never throw into the game.
- **Error/async patterns**: log a generic Error/Warn line plus a Trace line carrying only `ex.GetType().FullName` and `HResult`; never log raw exception messages. No `.Result` / `.Wait()` in mod source; keep `lock` bodies short and do I/O outside them.

## Key Directories

| Path | Purpose |
|---|---|
| `LivingRoots/` | Mod source: `ModEntry.cs`, `Constants.cs`, `Controllers/`, `Domain/` (root contracts + `Interfaces/`, `Models/`, `Services/`, `Visualization/`), `Services/` (+ `Visualization/` renderers), `Patches/`, `i18n/`, `manifest.json`. Not everything is in a subfolder — check the root first. |
| `LivingRoots.Tests/` | xUnit tests: root files plus `Invariants/`, `Architecture/`, `Verification/`, `HarvestQuality/`, `Fixtures/`, `Stubs/`. The only project with a test SDK. |
| `LivingRoots.Verification/`, `LivingRoots.Verification.Runner/` | Dev/CI-only in-game mod and headless CLI; reach production only via `ILivingRootsModApi`. Build-only, no test SDK. |
| `scripts/` | `tests/` (bash smoke suite), `lib/` (runner libs), `quality-gate/` (Python gate), `ci/`, `release-gate.sh`, `verify-scenario.sh`. |
| `specs/`, `.specify/` | Feature specs `NNN-slug/` and SDD tooling, constitution, assessments, validations, releases, ledger (`queue/concurrency.jsonl`), state (`memory/STATE.md`). |
| `docs/` | `quality-gate.md`, verification playbooks, ADRs, governance manifests. |
| `.archify/*/` | Generated diagrams — never hand-edit HTML; regenerate with `archify finalize`. |

## Development Commands

```bash
# Build (GamePath must hold game assemblies; -m:1 limits MSBuild node parallelism, not xUnit)
GamePath=/home/luis/stardew-assemblies dotnet build Stardew-LivingRoots.sln --configuration Release -m:1

# Test (only LivingRoots.Tests has a test SDK)
GamePath=/home/luis/stardew-assemblies dotnet test Stardew-LivingRoots.sln --configuration Release -m:1
GamePath=/home/luis/stardew-assemblies dotnet test Stardew-LivingRoots.sln -c Release --filter "FullyQualifiedName~SoilHealthServiceTests"

# Format / restore (locked restore is a hard gate)
dotnet format Stardew-LivingRoots.sln --verify-no-changes
dotnet restore --locked-mode

# Launch-free smoke and authoritative local release gate
SMOKE_SKIP_INTEGRATION=1 scripts/tests/run-all.sh
GamePath=/home/luis/stardew-assemblies scripts/release-gate.sh

# Cheap governance / quality checks
python3 scripts/ci/sdd-gate.py
bash scripts/ci/aggregate-gate.sh
PYTHONPATH=scripts/quality-gate python -m pytest scripts/quality-gate/tests -q

# Real SMAPI Gate 3 (human/owner-only for E attestation)
./scripts/verify-scenario.sh --scenario specs/004-playable-compost-loop/scenarios/compost-growth-hardening.scenario.json \
  --no-acquire --game-path "$HOME/.local/share/Steam/steamapps/common/Stardew Valley" --skip-build

# PR verification
gh pr checks <n> --watch --interval 30
```

`STARDEW_GAME_PATH` overrides the bundle path **only in the shell scripts** (`scripts/release-gate.sh`, `scripts/verify-scenario.sh`, `scripts/lib/preflight.sh`); direct `dotnet build|test` commands take the MSBuild property `GamePath=...` as shown above (csproj default is host-specific). `/home/luis/stardew-assemblies` is the known local bundle. `-m:1` exists because a swap-exhausted host hit `SIGABRT`/`MSB4166` on parallel Release builds. `scripts/release-gate.sh` uses `--disable-build-servers` for determinism.

## Code Conventions & Common Patterns

- **Style**: 4-space indent, LF, UTF-8, final newline; `dotnet_sort_system_directives_first=true`. **No expression-bodied methods** (`.editorconfig` is silent; `dotnet format --verify-no-changes` enforces it in gates). No `max_line_length` is configured — don't invent one.
- **Analyzers**: `TreatWarningsAsErrors`, `EnforceCodeStyleInBuild`, `AnalysisLevel=6.0-recommended` (deliberately pinned, not `latest`). Suppressions require a rule ID + documented reason; blanket `NoWarn`, `nosemgrep`, `.semgrepignore` and root-level severity `none` are forbidden. `.trivyignore` is a narrow expiring `CVE-…` register with `Owner:`/`Justification:`/`Expiry:`. No `NoWarn` exists in any csproj/props.
- **Naming**: one subject per file, `{Subject}Tests.cs`; test methods `Method_Scenario_ExpectedResult`. Spec/T numbers in comments (`T118`, `FR-009/A8`). No hard-coded magic numbers — tunables/IDs/keys/bands live in `ModConstants` (`LivingRoots/Constants.cs`). Changing heirloom/agrochemical magnitudes means syncing Constants + all three locales + tests.
- **i18n parity**: every player-facing string ships in `default`, `en`, `pt`; tests and `scripts/ci/i18n-parity-check.py` assert identical key sets. Refusal keys in `Constants.cs`, values in `i18n/*.json`.
- **State**: sparse cache, NaN = unknown. Never collapse unknown to zero except at explicit producer baselines (first compost, agrochemical/crioulo baseline = 100). Snapshot under lock, then I/O/logging/callbacks outside the lock.
- **Concurrency**: `Interlocked`/`Volatile` for `_state`; `lock` for caches/dedupe maps; first-wins per-tile locks. Handler fields are stored so `Dispose` detaches the exact delegate.
- **Git / governance**: commit with targeted `git add <file> && git commit -m "feat/fix/docs: <summary> — <file> — <why>"`. **Never `git add -A`** (repo root is full of gitignored artifacts); the `after_analyze` hook commits everything staged — check `git diff --cached --stat` first. Never force-push, enable auto-merge, simulate approval, or hand-edit `GATE3:BEGIN`/`END` blocks (runner-maintained). `STATE.md` and `escalations.yaml` preserve history (append/update via PR; never delete records); leases go in `.specify/queue/concurrency.jsonl`.
- **External writing**: PR bodies/comments and escalations must be didactic, with explicit URLs and `[EV]`/`[NV]`/`[INF]` labels; never paste credentials.

## Important Files

| Path | Role |
|---|---|
| `LivingRoots/ModEntry.cs` | Entry point, composition root, asset edits, Harmony setup, `GetApi`, disposal. `Entry` swallows wiring failures — missing services degrade fail-closed, not crash. |
| `LivingRoots/Constants.cs` | `ModConstants` — tunables, IDs, i18n keys, band edges, MP message types. |
| `LivingRoots/Controllers/ModController.cs` | Event orchestration, `_state`, host locks, MP sync, input/rendering, console command `lr_version`. |
| `LivingRoots/Services/{SoilHealthService,ModDataService}.cs` | Soil cache + sparse persistence; JSON persistence + path sanitization. |
| `LivingRoots/Domain/{SoilHealthSync,HeirloomIdentity}.cs`, `Domain/Services/HeirloomSoilMath.cs`, `Domain/Visualization/HealthCategory.cs` | Pure MP envelope/rules, crioulo identity/write math, category classification. |
| `LivingRoots/Patches/{HarvestPatches,HeirloomPatches,PatchTraceLog}.cs` | Harmony seams + never-throw trace logging. |
| `Directory.Build.props`, `.editorconfig`, `Stardew-LivingRoots.sln` | Analyzer policy, formatting, solution (4 projects). |
| `LivingRoots/LivingRoots.csproj`, `LivingRoots.Tests/LivingRoots.Tests.csproj` | GamePath/ModBuildConfig; net6 mod vs net10 test stack. |
| `dotnet-tools.json` (repo root, not `.config/`) | Pins `dotnet-reportgenerator-globaltool` 5.5.12. |
| `scripts/release-gate.sh`, `scripts/ci/aggregate-gate.sh` | 7-step local gate; 4-step no-toolchain CI aggregate (`sdd-gate`). |
| `.specify/memory/STATE.md`, `specs/024-pilha-escalonamentos-nivel5/registry/escalations.yaml` | Durable state and SWE escalation queue. |

## Runtime/Tooling Preferences

- **.NET**: no `global.json`; CI pins SDK **10.0.x** (format/build/test toolchain), target frameworks: mod + verification mod `net6.0` (SMAPI boundary — **cannot be retargeted**), tests + verification runner `net10.0` (SDK 18.12 / xunit 4.0.1 compatibility work). `LangVersion=latest`, `RollForward=Major`, overflow checking on project-wide; only intentional `unchecked(...)` is the flag-clear in `ModController`.
- **Game assemblies**: private release `lfgranja/stardew-raizes-vivas-builddeps` (`gamepath-v1` / `gamepath.zip`), downloaded with `BUILDDEPS_TOKEN` (Actions **and** Dependabot secret). Built-in `GITHUB_TOKEN` cannot reach it. A check failing with `::error::BUILDDEPS_TOKEN is not set` means **provisioning, not a source regression** — never paint or relax a check.
- **NuGet**: `dotnet` CLI, default feeds, no central package management; `packages.lock.json` + `dotnet restore --locked-mode` are hard gates. Key pins: ModBuildConfig 4.4.0, SonarAnalyzer.CSharp 10.38.0.16364, NetAnalyzers 11.0.100, xUnit 2.9.2, Moq 4.20.72, FsCheck 2.16.6, coverlet 10.1.1, Test SDK 18.12.0, STJ 11.0.0. `Microsoft.Coyote` is package-only (unused).
- **Python / tools**: `python3` 3.12 gate scripts with `PYTHONPATH=scripts/quality-gate`; `semgrep==1.182.1` in `requirements-ci.txt`; local tools restored via `dotnet tool restore` from root `dotnet-tools.json`; `npx --yes jscpd@5.4.2` is the duplication gate.
- **CI / merge**: GitHub Actions, CLI `gh`. `dev` requires `sdd-gate` + `Build and Test`, `strict:true`, 0 reviews, `enforce_admins:true`; `main` requires `sdd-gate` + 1 distinct approver, `strict:true`, signatures, and currently `enforce_admins:false` (owner decision `GOV-ADMIN-BYPASS`). Green `sdd-gate` alone does **not** prove build/test/format.
- **Deploy gap**: `.github/workflows/release.yml` triggers only on tags `v*.*.*` with `vars.BUILDDEPS_ENABLED == 'true'`; merging `main` does **not** deploy. Promotion/deploy/tag are human-only.
- **Surface**: CLI/headless — no product UI. `browser-use`/`computer-use` are not applicable; evidence is terminal output plus `gh` rollup. Never fabricate a screenshot.

## Testing & QA

- **Frameworks**: xUnit 2.9.2 with global `using Xunit;` (`LivingRoots.Tests/Usings.cs`), Moq 4.20.72, FsCheck/FsCheck.Xunit 2.16.6 (`[Property(MaxTest=100)]`), coverlet 10.1.1 (cobertura), `LivingRoots.Tests` is `net10.0`.
- **Global state**: `GameStateFixture.Install()` installs process-global `Game1` statics and is required in many constructors. xUnit parallelism is disabled assembly-wide (`AssemblyInfo.cs`) because of that global state; fixtures now use `RuntimeHelpers.GetUninitializedObject` and `System.Threading.Lock`.
- **Categories**: unit (Moq + `Stubs/`), integration/contract, architecture/governance source-scanning (`Architecture/DomainLayeringTests.cs`, `ConstitutionGovernanceTests.cs`, `ProductionSourceGuardTests.cs`), property-based invariants (`Invariants/`, bounds derived from `ModConstants`), concurrency/multiplayer, i18n parity (`HeirloomI18nTests.cs`, `AgrochemicalContentParityTests.cs`), and headless verification (`Verification/`). `VerificationPipelineTests.cs` is *not* runner tests — it is SC-008 rollback; runner tests live in `Verification/`.
- **Gotchas**: `GameStateFixture` global statics mean a missing fixture fails inside game code, not in the code under test. Add new tests only when they catch a plausible consumer-visible bug; deterministic, isolated, full-suite-safe. Avoid tautologies and source-text assertions unless the test is explicitly a governance/architecture guard.
- **Coverage**: `.coverage-baseline` (lines=76.9, branches=67.6) and `.jscpd-baseline.json` (0% duplication) ratchet only in the improving direction. `coverlet.runsettings` forces cobertura and **excludes** verification projects, `ModController`, `ModDataService`, `HarvestPatches`, and other hard-to-test classes — the baseline does not measure them.
- **Gate 3 discipline**: real SMAPI session requires three independent signals — `soilHealthStateDelta`, `cropPhaseDelta`, `smapiLog`. Runner `partial` (missing signal) → exit 19; `promotion.sh` alone yields `machine-pass`; `verified` is a human-only E attestation ("atested-by: <nome> (human)"). Never claim "verified by build / N passed".
- **CI trust boundary**: `sdd-gate` runs with no .NET toolchain and no secrets; `build_and_test.yml` and `release.yml` are gated on `BUILDDEPS_ENABLED` + token; `verify-scenario.yml` is `continue-on-error` best-effort. A red check saying `BUILDDEPS_TOKEN is not set` is provisioning; a red `Build and Test` after restore is a source regression.
