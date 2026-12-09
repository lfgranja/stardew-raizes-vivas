#!/usr/bin/env bash
set -Eeuo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)/lib/runner-harness.sh"

# runner-harness.sh sources every scripts/lib/*.sh (including logging.sh and
# retention.sh) before this file runs, so audit_event/audit_store_export are
# already defined and RUNNER_LOG_DIR assignments below happen AFTER sourcing.

# audit functions exist
for fn in audit_event audit_store_export; do
    if declare -F "$fn" >/dev/null 2>&1; then pass "function $fn defined"; else fail "function $fn defined" "missing"; fi
done

audit_line_count() {
    if [[ -f "$1" ]]; then
        wc -l < "$1" | tr -d ' '
    else
        printf '0'
    fi
}

# (a) canonical audit line: status=401 extra, runId from GITHUB_RUN_ID
unset RUNNER_RUN_ID RUN_ID 2>/dev/null || true
GITHUB_RUN_ID="bf05-fake-run-401"
export GITHUB_RUN_ID

audit_dir_a="$HARNESS_SANDBOX/audit-a"
mkdir -p -- "$audit_dir_a"
RUNNER_LOG_DIR="$audit_dir_a"
audit_file_a="$audit_dir_a/audit.jsonl"
audit_event "acquisition_token_rejected" "outcome=failure" "resource=asset:a.zip" "status=401" >/dev/null 2>&1 || true
assert_file_exists "$audit_file_a" "audit_event writes audit.jsonl under RUNNER_LOG_DIR"

if python3 - "$audit_file_a" <<'PY'
import json, re, sys
lines = [ln for ln in open(sys.argv[1], encoding="utf-8").read().splitlines() if ln.strip()]
rec = json.loads(lines[-1])
ts = rec.get("timestamp")
sys.exit(0 if isinstance(ts, str) and re.fullmatch(r"\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d+)?Z", ts) else 1)
PY
then pass "audit line timestamp is ISO8601 Z"; else fail "audit line timestamp is ISO8601 Z" "last audit line timestamp missing or malformed"; fi

if python3 - "$audit_file_a" <<'PY'
import json, sys
lines = [ln for ln in open(sys.argv[1], encoding="utf-8").read().splitlines() if ln.strip()]
rec = json.loads(lines[-1])
sys.exit(0 if type(rec.get("status")) is int and rec["status"] == 401 else 1)
PY
then pass "audit line status is integer 401"; else fail "audit line status is integer 401" "status missing, non-integer, or != 401"; fi

if python3 - "$audit_file_a" "$GITHUB_RUN_ID" <<'PY'
import json, sys
fake_run_id = sys.argv[2]
lines = [ln for ln in open(sys.argv[1], encoding="utf-8").read().splitlines() if ln.strip()]
rec = json.loads(lines[-1])
required = {"timestamp", "actor", "action", "outcome", "resource", "runId"}
ok = (
    required.issubset(rec)
    and rec.get("actor") == "runner"
    and rec.get("action") == "acquisition_token_rejected"
    and rec.get("outcome") == "failure"
    and rec.get("resource") == "asset:a.zip"
    and rec.get("runId") == fake_run_id
)
sys.exit(0 if ok else 1)
PY
then pass "audit line carries canonical actor/action/outcome/resource/runId keys"; else fail "audit line carries canonical actor/action/outcome/resource/runId keys" "canonical keys or values missing/mismatched"; fi

audit_count_a="$(audit_line_count "$audit_file_a")"

# (b) RUNNER_LOG_DIR assigned after sourcing is honored at call time
audit_dir_b="$HARNESS_SANDBOX/audit-b"
mkdir -p -- "$audit_dir_b"
RUNNER_LOG_DIR="$audit_dir_b"
audit_file_b="$audit_dir_b/audit.jsonl"
audit_event "acquisition_token_rejected" "outcome=failure" "resource=asset:b.zip" "status=403" >/dev/null 2>&1 || true
assert_file_exists "$audit_file_b" "RUNNER_LOG_DIR reassigned after sourcing is honored"
assert_eq "$audit_count_a" "$(audit_line_count "$audit_file_a")" "previous RUNNER_LOG_DIR no longer receives audit lines"

if python3 - "$audit_file_b" <<'PY'
import json, sys
lines = [ln for ln in open(sys.argv[1], encoding="utf-8").read().splitlines() if ln.strip()]
rec = json.loads(lines[-1])
ok = type(rec.get("status")) is int and rec["status"] == 403 and rec.get("resource") == "asset:b.zip"
sys.exit(0 if ok else 1)
PY
then pass "audit line after reassignment lands in new RUNNER_LOG_DIR"; else fail "audit line after reassignment lands in new RUNNER_LOG_DIR" "new dir audit line missing or mismatched"; fi

# (c) audit_store_export with RUNNER_AUDIT_STORE unset/empty is a no-op.
# Non-vacuous: a sentinel dest file (the path a mistaken export would write
# to) must stay byte-identical, and no new file may appear in the sandbox.
unset RUNNER_AUDIT_STORE 2>/dev/null || true
unset_dest="$HARNESS_SANDBOX/store-unset.jsonl"
printf 'sentinel-unset\n' > "$unset_dest"
unset_dest_sum_before="$(sha256sum -- "$unset_dest" | awk '{print $1}')"
unset_files_before="$(find "$HARNESS_SANDBOX" -type f | wc -l | tr -d ' ')"
call_runner_func audit_store_export "$audit_file_a"
assert_fn_code 0 "audit_store_export with unset RUNNER_AUDIT_STORE exits 0"
assert_eq "$unset_dest_sum_before" "$(sha256sum -- "$unset_dest" | awk '{print $1}')" "unset RUNNER_AUDIT_STORE leaves sentinel dest byte-identical"
assert_eq "$unset_files_before" "$(find "$HARNESS_SANDBOX" -type f | wc -l | tr -d ' ')" "unset RUNNER_AUDIT_STORE creates no new files"

RUNNER_AUDIT_STORE=""
call_runner_func audit_store_export "$audit_file_a"
assert_fn_code 0 "audit_store_export with empty RUNNER_AUDIT_STORE exits 0"
assert_eq "$unset_dest_sum_before" "$(sha256sum -- "$unset_dest" | awk '{print $1}')" "empty RUNNER_AUDIT_STORE leaves sentinel dest byte-identical"
assert_eq "$unset_files_before" "$(find "$HARNESS_SANDBOX" -type f | wc -l | tr -d ' ')" "empty RUNNER_AUDIT_STORE creates no new files"
unset RUNNER_AUDIT_STORE 2>/dev/null || true

# (d) path dest: lines exported, second run dedupes
path_dest="$HARNESS_SANDBOX/audit-store/store.jsonl"
RUNNER_AUDIT_STORE="$path_dest"
call_runner_func audit_store_export "$audit_file_a"
assert_fn_code 0 "audit_store_export to path dest exits 0"
assert_file_exists "$path_dest" "audit_store_export to path dest creates dest file"
assert_eq "$(audit_line_count "$audit_file_a")" "$(audit_line_count "$path_dest")" "path dest receives every source line"
path_dest_count="$(audit_line_count "$path_dest")"
call_runner_func audit_store_export "$audit_file_a"
assert_fn_code 0 "audit_store_export second run to path dest exits 0"
assert_eq "$path_dest_count" "$(audit_line_count "$path_dest")" "audit_store_export second run dedupes (line count unchanged)"

# (e) https dest: warn-and-succeed no-op, no local dest file.
# Non-vacuous: assert the captured warning (call_runner_func merges stderr
# into RUNNER_FN_OUT) and that the sandbox tree gains no new file.
https_files_before="$(find "$HARNESS_SANDBOX" -type f | wc -l | tr -d ' ')"
RUNNER_AUDIT_STORE="https://audit-store.example.invalid/audit.jsonl"
call_runner_func audit_store_export "$audit_file_a"
assert_fn_code 0 "audit_store_export with https RUNNER_AUDIT_STORE exits 0"
case "$RUNNER_FN_OUT" in
    *"https URL; skipping export"*) pass "audit_store_export with https dest warns and skips" ;;
    *) fail "audit_store_export with https dest warns and skips" "captured output missing https warning: $RUNNER_FN_OUT" ;;
esac
assert_eq "$https_files_before" "$(find "$HARNESS_SANDBOX" -type f | wc -l | tr -d ' ')" "audit_store_export with https dest creates no local file"
unset RUNNER_AUDIT_STORE 2>/dev/null || true

# (f) export filters status-less/malformed lines: consumer treats a missing
# or non-integer status as malformed whole-store failure.
filtered_src="$HARNESS_SANDBOX/audit-filtered-src.jsonl"
printf '%s\n' '{"action":"retention_deleted","outcome":"completed"}' '{"action":"acquisition_token_rejected","outcome":"failure","status":403}' '{"action":"acquisition_token_rejected","outcome":"failure","status":"403"}' > "$filtered_src"
filtered_dest="$HARNESS_SANDBOX/audit-store-filtered/store.jsonl"
RUNNER_AUDIT_STORE="$filtered_dest"
call_runner_func audit_store_export "$filtered_src"
assert_fn_code 0 "audit_store_export with mixed-status source exits 0"
assert_eq "1" "$(audit_line_count "$filtered_dest")" "dest receives only the integer-status line"
assert_contains_file "$filtered_dest" '"status":403' "dest contains the status=403 line"
if grep -Fq -- 'retention_deleted' "$filtered_dest" 2>/dev/null; then fail "dest excludes status-less line" "status-less line present in dest"; else pass "dest excludes status-less line"; fi
if grep -Fq -- '"status":"403"' "$filtered_dest" 2>/dev/null; then fail "dest excludes non-integer status line" "string-status line present in dest"; else pass "dest excludes non-integer status line"; fi
unset RUNNER_AUDIT_STORE 2>/dev/null || true

finish_tests
