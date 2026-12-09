# Test Roadmap — PR #837 JsonSchema.Net 9.7.1

## Scope

- PR #837: bump `JsonSchema.Net` 9.7.0 → 9.7.1 in `LivingRoots.Verification.Runner/LivingRoots.Verification.Runner.csproj`.
- `LivingRoots.Tests/packages.lock.json` (generated lock, Tests project): stale transitive pin `[9.7.0, )` / resolved 9.7.0 causes NU1004 under `restore --locked-mode`. Regenerated via `dotnet restore LivingRoots.Tests/LivingRoots.Tests.csproj --force-evaluate` (with `GamePath=/home/luis/stardew-assemblies`) so JsonSchema.Net requested/resolved = 9.7.1.
- No production code changes.

## Steps

1. Local lock check: `GamePath=/home/luis/stardew-assemblies dotnet restore LivingRoots.Tests/LivingRoots.Tests.csproj --locked-mode` succeeds (no NU1004).
2. Remote (exact PR head SHA): `build-analysis`, `Check Formatting`, and `verify` jobs pass.
3. Required gates at exact head: `sdd-gate` and `Build and Test` pass on the pushed head commit (not a stale SHA).

## Rollback

Revert the lock-regeneration commit (`LivingRoots.Tests/packages.lock.json` JsonSchema.Net entries); Runner can remain at 9.7.1 only if Tests lock is consistent — otherwise revert the whole PR #837 bump commit(s).
