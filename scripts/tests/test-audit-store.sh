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

# (c) audit_store_export with RUNNER_AUDIT_STORE unset/empty is a no-op
unset RUNNER_AUDIT_STORE 2>/dev/null || true
unset_dest="$HARNESS_SANDBOX/store-unset.jsonl"
call_runner_func audit_store_export "$audit_file_a"
assert_fn_code 0 "audit_store_export with unset RUNNER_AUDIT_STORE exits 0"
assert_file_absent "$unset_dest" "audit_store_export with unset RUNNER_AUDIT_STORE creates no dest file"

RUNNER_AUDIT_STORE=""
call_runner_func audit_store_export "$audit_file_a"
assert_fn_code 0 "audit_store_export with empty RUNNER_AUDIT_STORE exits 0"
assert_file_absent "$unset_dest" "audit_store_export with empty RUNNER_AUDIT_STORE creates no dest file"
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

# (e) https dest: warn-and-succeed no-op, no local dest file
https_local_dest="$HARNESS_SANDBOX/https-store.jsonl"
RUNNER_AUDIT_STORE="https://audit-store.example.invalid/audit.jsonl"
call_runner_func audit_store_export "$audit_file_a"
assert_fn_code 0 "audit_store_export with https RUNNER_AUDIT_STORE exits 0"
assert_file_absent "$https_local_dest" "audit_store_export with https dest creates no local dest file"
unset RUNNER_AUDIT_STORE 2>/dev/null || true

finish_tests
