# scripts/lib/retention.sh — durable-store retention / WORM (spec 010, T061).

if [ -n "${_LR_RETENTION_LOADED:-}" ]; then
    return 0 2>/dev/null || exit 0
fi
_LR_RETENTION_LOADED=1

# shellcheck source=common.sh
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)/common.sh"

_RETENTION_MIN_DAYS_DEFAULT=365
_RETENTION_APP_LOG_DAYS=30

retention_now_iso() { lr_now_iso; }

# retention_receipt <bundle_dir>  -> prints receipt id, writes receipt file (append-only).
retention_receipt() {
    if [[ $# -lt 1 ]]; then
        log_error "retention_receipt: usage: retention_receipt <bundle_dir>"
        return "$EXIT_USAGE_ERROR"
    fi
    local bundle="$1"
    mkdir -p "$bundle" 2>/dev/null || true
    local ts id receipt
    ts="$(lr_now_iso)"
    id="receipt-$(date -u +%s)-$$"
    receipt="$bundle/retention-receipt.json"
    python3 - "$receipt" "$id" "$ts" "$bundle" <<'PY'
import json, os, sys
path, rid, ts, bundle = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
entry = {"receiptId": rid, "createdAt": ts, "bundle": bundle, "retentionDays": 365}
# append-only: read existing list
existing = []
if os.path.isfile(path):
    try:
        with open(path) as f:
            existing = json.load(f)
        if not isinstance(existing, list):
            existing = [existing]
    except Exception:
        existing = []
existing.append(entry)
tmp = path + ".tmp"
with open(tmp, "w") as f:
    json.dump(existing, f, indent=2)
    f.write("\n")
os.replace(tmp, path)
print(rid)
PY
    return 0
}

# retention_record_timestamp <artifact_path> [store_dir] -> writes per-artifact retention timestamp.
retention_record_timestamp() {
    local artifact="$1"
    local store="${2:-${RUNNER_RETENTION_STORE:-}}"
    if [[ -z "$store" ]]; then
        store="${RUNNER_LOG_DIR:-/tmp}/retention"
    fi
    mkdir -p "$store" 2>/dev/null || true
    local ts
    ts="$(lr_now_iso)"
    python3 - "$store/retention-timestamps.json" "$artifact" "$ts" <<'PY'
import json, os, sys
path, art, ts = sys.argv[1], sys.argv[2], sys.argv[3]
data = {}
if os.path.isfile(path):
    try:
        with open(path) as f:
            data = json.load(f)
    except Exception:
        data = {}
data[art] = {"retentionUntil": None, "recordedAt": ts}
# default retention 365 days
import datetime
try:
    dt = datetime.datetime.fromisoformat(ts.replace("Z","+00:00"))
    until = dt + datetime.timedelta(days=365)
    data[art]["retentionUntil"] = until.strftime("%Y-%m-%dT%H:%M:%S.%f")[:-3] + "Z"
except Exception:
    pass
tmp = path + ".tmp"
with open(tmp, "w") as f:
    json.dump(data, f, indent=2)
    f.write("\n")
os.replace(tmp, path)
PY
    return 0
}

# retention_check_expiry <created_iso> <min_days>  -> 0 if expired (now >= created+min_days), 1 otherwise
retention_check_expiry() {
    if [[ $# -lt 2 ]]; then
        log_error "retention_check_expiry: usage: <created_iso> <min_days>"
        return "$EXIT_USAGE_ERROR"
    fi
    python3 - "$1" "$2" <<'PY'
import sys, datetime
created = sys.argv[1]
min_days = int(sys.argv[2])
try:
    dt = datetime.datetime.fromisoformat(created.replace("Z","+00:00"))
except Exception:
    sys.exit(2)
now = datetime.datetime.now(datetime.timezone.utc)
expiry = dt + datetime.timedelta(days=min_days)
sys.exit(0 if now >= expiry else 1)
PY
}

# retention_export <src> <dest>  -> append-only export (WORM): copy src to dest if not present; never overwrite.
retention_export() {
    if [[ $# -lt 2 ]]; then
        log_error "retention_export: usage: <src> <dest>"
        return "$EXIT_USAGE_ERROR"
    fi
    local src="$1" dest="$2"
    if [[ ! -e "$src" ]]; then
        log_error "retention_export: source missing: $src"
        return "$EXIT_ERRORED"
    fi
    mkdir -p "$(dirname "$dest")" 2>/dev/null || true
    if [[ -e "$dest" ]]; then
        # append-only: do not overwrite
        log_warn "retention_export: destination exists, skipping (WORM): $dest"
        return 0
    fi
    if [[ -d "$src" ]]; then
        cp -a "$src" "$dest"
    else
        cp -p "$src" "$dest"
    fi
    return 0
}
# _audit_store_filter_valid <src> -> stdout: only lines satisfying the
# consumer contract (security-aggregation.yml): a JSON object with a
# non-empty string "timestamp" and a "status" that is an integer or a
# numeric string coercible via int(). A substring match is not enough: a
# status-less line whose resource value contains the literal text
# "status":403 must not validate, and status-less lines (e.g. retention
# events) are skipped rather than poisoning the whole store.
_audit_store_filter_valid() {
    local src="$1"
    if command -v python3 >/dev/null 2>&1; then
        python3 - "$src" <<'PY'
import json
import sys


def _is_valid(line):
    try:
        obj = json.loads(line)
    except ValueError:
        return False
    if not isinstance(obj, dict):
        return False
    timestamp = obj.get("timestamp")
    if not isinstance(timestamp, str) or not timestamp:
        return False
    if "status" not in obj:
        return False
    status = obj["status"]
    if type(status) is int:
        return True
    if isinstance(status, str):
        try:
            int(status)
        except ValueError:
            return False
        return True
    return False


with open(sys.argv[1], encoding="utf-8", errors="replace") as fh:
    for raw in fh:
        line = raw.rstrip("\r\n")
        if line and _is_valid(line):
            print(line)
PY
    else
        # Fallback when python3 is unavailable: strict anchored grep. It
        # cannot parse JSON, so it requires "timestamp" as the first key
        # and a bare-integer status; unconfirmed lines are dropped (fail
        # closed) rather than risk poisoning the whole store.
        grep -E '^\{"timestamp":"[^"]+",.*"status":-?[0-9]+[,}]' -- "$src" || true
    fi
}

_audit_store_export_append() {
    local src="$1" dest="$2" line
    while IFS= read -r line || [[ -n "$line" ]]; do
        [[ -z "$line" ]] && continue
        if ! grep -Fxq -- "$line" "$dest" 2>/dev/null; then
            printf '%s\n' "$line" >> "$dest"
        fi
    done < <(_audit_store_filter_valid "$src")
}

# audit_store_export [src] -> append canonical audit lines to RUNNER_AUDIT_STORE.
# Unset/empty store, https destination, src==dest, and missing src are warn-and-succeed no-ops.
audit_store_export() {
    local dest="${RUNNER_AUDIT_STORE:-}"
    if [[ -z "$dest" ]]; then
        return 0
    fi
    local src="${1:-${RUNNER_LOG_DIR:-/tmp/runner-log}/audit.jsonl}"
    case "$dest" in
        https://*)
            log_warn "audit_store_export: RUNNER_AUDIT_STORE is an https URL; skipping export (no network write)"
            return 0
            ;;
    esac
    if [[ ! -f "$src" ]]; then
        log_warn "audit_store_export: source missing, skipping: $src"
        return 0
    fi
    if [[ "$src" == "$dest" ]]; then
        return 0
    fi
    if [[ -e "$dest" ]]; then
        local src_real dest_real
        src_real="$(realpath -- "$src" 2>/dev/null || printf '%s' "$src")"
        dest_real="$(realpath -- "$dest" 2>/dev/null || printf '%s' "$dest")"
        if [[ "$src_real" == "$dest_real" ]]; then
            return 0
        fi
    fi
    mkdir -p "$(dirname -- "$dest")" 2>/dev/null || true
    if command -v flock >/dev/null 2>&1; then
        (
            flock -x 9
            _audit_store_export_append "$src" "$dest"
        ) 9>>"$dest" 2>/dev/null || true
        return 0
    fi
    local lock_dir="${dest}.lockdir" attempts=0
    while ! mkdir -- "$lock_dir" 2>/dev/null; do
        attempts=$((attempts + 1))
        if (( attempts >= 50 )); then
            log_warn "audit_store_export: could not acquire lock, skipping: $dest"
            return 0
        fi
        sleep 0.1
    done
    _audit_store_export_append "$src" "$dest"
    rmdir -- "$lock_dir" 2>/dev/null || true
    return 0
}


# retention_delete_guarded <path> <created_iso> [min_days] [approval_env_var]
# Refuses deletion before expiry; requires approval after expiry; writes audit event.
retention_delete_guarded() {
    if [[ $# -lt 2 ]]; then
        log_error "retention_delete_guarded: usage: <path> <created_iso> [min_days]"
        return "$EXIT_USAGE_ERROR"
    fi
    local path="$1" created="$2" min_days="${3:-365}"
    # Check expiry
    if ! retention_check_expiry "$created" "$min_days"; then
        log_error "retention_delete_guarded: refusal: before expiry ($min_days days)"
        # audit event
        audit_event "retention_delete_refused" "outcome=refused" "resource=$path" "reason=before-expiry" "created=$created"
        return "$EXIT_POLICY"
    fi
    # Approval gate
    if [[ "${RUNNER_DELETION_APPROVED:-0}" != "1" && "${RETENTION_DELETE_APPROVED:-0}" != "1" ]]; then
        log_error "retention_delete_guarded: refusal: approval required"
        audit_event "retention_delete_refused" "outcome=refused" "resource=$path" "reason=no-approval" "created=$created"
        return "$EXIT_POLICY"
    fi
    # Perform deletion
    rm -rf -- "$path"
    audit_event "retention_delete_approved" "outcome=approved" "resource=$path" "created=$created"
    return 0
}

export -f retention_receipt retention_record_timestamp retention_check_expiry \
          retention_export retention_delete_guarded audit_store_export
