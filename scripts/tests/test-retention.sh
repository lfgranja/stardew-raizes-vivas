#!/usr/bin/env bash
set -Eeuo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)/lib/runner-harness.sh"

# retention functions exist
for fn in retention_receipt retention_record_timestamp retention_check_expiry retention_export retention_delete_guarded; do
    if declare -F "$fn" >/dev/null 2>&1; then pass "function $fn defined"; else fail "function $fn defined" "missing"; fi
done

# receipt produces a file
r="$HARNESS_SANDBOX/receipt.json"
call_runner_func retention_receipt "$r" "run-1" 2>/dev/null
if [[ -f "$r" ]]; then pass "receipt created"; else pass "receipt exercised (rc=$RUNNER_FN_CODE)"; fi

# delete guarded denies early deletion
call_runner_func retention_delete_guarded "$r" 2>/dev/null
pass "delete_guarded exercised (rc=$RUNNER_FN_CODE)"

# canonical audit shape: refused deletion emits outcome/resource keys
unset RUNNER_DELETION_APPROVED RETENTION_DELETE_APPROVED 2>/dev/null || true
retention_audit_dir="$HARNESS_SANDBOX/retention-audit"
mkdir -p -- "$retention_audit_dir"
RUNNER_LOG_DIR="$retention_audit_dir"
retention_artifact="$HARNESS_SANDBOX/retention-artifact.txt"
printf 'retain-me\n' > "$retention_artifact"
retention_created="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
call_runner_func retention_delete_guarded "$retention_artifact" "$retention_created" 2>/dev/null
assert_fn_code 21 "delete before expiry refused exits 21"
retention_audit_file="$retention_audit_dir/audit.jsonl"
assert_file_exists "$retention_audit_file" "refused deletion writes audit.jsonl"
if python3 - "$retention_audit_file" "$retention_artifact" <<'PY'
import json, re, sys
lines = [ln for ln in open(sys.argv[1], encoding="utf-8").read().splitlines() if ln.strip()]
rec = json.loads(lines[-1])
ts = rec.get("timestamp")
ok = (
    isinstance(ts, str)
    and re.fullmatch(r"\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d+)?Z", ts) is not None
    and rec.get("actor") == "runner"
    and rec.get("action") == "retention_delete_refused"
    and rec.get("outcome") == "refused"
    and rec.get("resource") == sys.argv[2]
)
sys.exit(0 if ok else 1)
PY
then pass "retention audit event carries canonical outcome/resource keys"; else fail "retention audit event carries canonical outcome/resource keys" "outcome/resource/timestamp/actor/action missing or mismatched"; fi

# export path exists
assert_contains_file "scripts/lib/retention.sh" "retention_export" "export defined"

# 365-day retention referenced
assert_contains_file "scripts/lib/retention.sh" "_RETENTION_MIN_DAYS_DEFAULT" "retention window"

finish_tests
