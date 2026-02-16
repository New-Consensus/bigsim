#!/usr/bin/env bash
# run-cloud-sim.sh — Spin up Hetzner Cloud server, run simulations, fetch results, destroy server
# Usage: ./run-cloud-sim.sh --seeds 10 --households 20000 [--server-type ccx63] [--location fsn1] [--name crashlab-NNN]
set -euo pipefail

# ── Colors ──────────────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'
CYAN='\033[0;36m'; MAGENTA='\033[0;35m'; BOLD='\033[1m'; DIM='\033[2m'; NC='\033[0m'

info()  { echo -e "${BLUE}ℹ${NC}  $*"; }
ok()    { echo -e "${GREEN}✓${NC}  $*"; }
warn()  { echo -e "${YELLOW}⚠${NC}  $*"; }
err()   { echo -e "${RED}✗${NC}  $*" >&2; }
phase() {
    echo -e "\n${BOLD}${MAGENTA}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BOLD}${MAGENTA}  $*${NC}"
    echo -e "${BOLD}${MAGENTA}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"
}
timer() { date +%s; }
elapsed() {
    local secs=$(($(timer) - $1))
    printf '%dm%02ds' $((secs/60)) $((secs%60))
}

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OVERALL_START=$(timer)

# ── Defaults ────────────────────────────────────────────────────────────────
SEEDS=""
HOUSEHOLDS=""
SERVER_TYPE="ccx63"
LOCATION="fsn1"
SERVER_NAME="crashlab-$(date +%s | tail -c 7)"
SSH_KEY_PATH="$HOME/.ssh/crashlab-cloud"
DEPLOY_KEY_PATH="$HOME/.ssh/crashlab-deploy"
TOKEN_FILE="$HOME/.config/hcloud/hetzner-token"
HCLOUD_SSH_KEY_NAME="crashlab-cloud"
IMAGE="ubuntu-24.04"
RESULTS_BASE="$HOME/repos/beforeit-sim/cloud/results"
SERVER_IP=""
SERVER_CREATED=false

# Hourly rates (EUR) — update as Hetzner changes pricing
declare -A HOURLY_RATES=(
    [ccx13]=0.0720    # 2 cores, 8GB
    [ccx23]=0.1440    # 4 cores, 16GB
    [ccx33]=0.2520    # 8 cores, 32GB
    [ccx43]=0.2880    # 16 cores, 64GB
    [ccx53]=0.4080    # 32 cores, 128GB
    [ccx63]=0.4620    # 48 cores, 192GB
)

# ── Parse arguments ─────────────────────────────────────────────────────────
usage() {
    cat <<EOF
Usage: $(basename "$0") --seeds N --households N [OPTIONS]

Required:
  --seeds N          Number of simulation seeds to run (1 per parallel process)
  --households N     Number of households per simulation

Options:
  --server-type TYPE Server type (default: ccx63)
  --location LOC     Hetzner location (default: fsn1)
  --name NAME        Server name (default: crashlab-XXXXXX)
  --help             Show this help

Server types (dedicated CPU):
  ccx13  2 cores / 8GB   ~€0.07/hr
  ccx23  4 cores / 16GB  ~€0.14/hr
  ccx33  8 cores / 32GB  ~€0.25/hr
  ccx43  16 cores / 64GB ~€0.29/hr
  ccx53  32 cores / 128GB ~€0.41/hr
  ccx63  48 cores / 192GB ~€0.46/hr

Locations:
  fsn1   Falkenstein, Germany (default)
  nbg1   Nuremberg, Germany
  hel1   Helsinki, Finland
  ash    Ashburn, USA
  hil    Hillsboro, USA
EOF
    exit 0
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --seeds)      SEEDS="$2"; shift 2 ;;
        --households) HOUSEHOLDS="$2"; shift 2 ;;
        --server-type) SERVER_TYPE="$2"; shift 2 ;;
        --location)   LOCATION="$2"; shift 2 ;;
        --name)       SERVER_NAME="$2"; shift 2 ;;
        --help)       usage ;;
        *) err "Unknown option: $1"; usage ;;
    esac
done

if [[ -z "$SEEDS" ]] || [[ -z "$HOUSEHOLDS" ]]; then
    err "Both --seeds and --households are required"
    usage
fi

# ── Validate prerequisites ──────────────────────────────────────────────────
phase "Preflight Checks"

if ! command -v hcloud &>/dev/null; then
    err "hcloud CLI not found. Run ./setup-hetzner.sh first"
    exit 1
fi
ok "hcloud CLI: $(hcloud version)"

if [[ ! -f "$TOKEN_FILE" ]]; then
    err "Hetzner token not found at $TOKEN_FILE. Run ./setup-hetzner.sh first"
    exit 1
fi
export HCLOUD_TOKEN=$(cat "$TOKEN_FILE")
ok "API token loaded"

if [[ ! -f "$SSH_KEY_PATH" ]]; then
    err "SSH key not found at $SSH_KEY_PATH. Run ./setup-hetzner.sh first"
    exit 1
fi
ok "SSH key: $SSH_KEY_PATH"

if [[ ! -f "$DEPLOY_KEY_PATH" ]]; then
    err "Deploy key not found at $DEPLOY_KEY_PATH. Run ./setup-hetzner.sh first"
    exit 1
fi
ok "Deploy key: $DEPLOY_KEY_PATH"

HOURLY_RATE=${HOURLY_RATES[$SERVER_TYPE]:-0.46}

info "Configuration:"
info "  Seeds:       $SEEDS"
info "  Households:  $HOUSEHOLDS"
info "  Server:      $SERVER_TYPE @ $LOCATION"
info "  Image:       $IMAGE"
info "  Rate:        ~€${HOURLY_RATE}/hr"
echo ""

# ── SSH helper ──────────────────────────────────────────────────────────────
SSH_OPTS="-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=10 -o LogLevel=ERROR -i $SSH_KEY_PATH"

remote() {
    ssh $SSH_OPTS "root@${SERVER_IP}" "$@"
}

remote_bg() {
    # Run command on remote, detach from terminal
    ssh $SSH_OPTS "root@${SERVER_IP}" "nohup bash -c '$*' > /tmp/sim-output.log 2>&1 &"
}

# ── Cleanup trap ────────────────────────────────────────────────────────────
cleanup() {
    local exit_code=$?
    echo ""
    if [[ "$SERVER_CREATED" == true ]]; then
        phase "Cleanup"
        warn "Destroying server '$SERVER_NAME'..."
        if hcloud server delete "$SERVER_NAME" 2>/dev/null; then
            ok "Server '$SERVER_NAME' destroyed"
        else
            err "FAILED to destroy server '$SERVER_NAME' — destroy it manually!"
            err "  hcloud server delete $SERVER_NAME"
        fi
    fi

    local total_secs=$(( $(timer) - OVERALL_START ))
    local cost=$(echo "scale=4; $HOURLY_RATE * $total_secs / 3600" | bc)

    echo ""
    echo -e "${BOLD}${CYAN}━━━ Summary ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "  Total wall time: ${BOLD}$(elapsed $OVERALL_START)${NC}"
    echo -e "  Est. cost:       ${BOLD}~€${cost}${NC} (${SERVER_TYPE} @ €${HOURLY_RATE}/hr)"
    if [[ $exit_code -ne 0 ]]; then
        echo -e "  Status:          ${RED}${BOLD}FAILED${NC} (exit code $exit_code)"
    else
        echo -e "  Status:          ${GREEN}${BOLD}SUCCESS${NC}"
    fi
    echo -e "${BOLD}${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
}

trap cleanup EXIT

# ── Phase 1: Create server ──────────────────────────────────────────────────
phase "Phase 1: Create Server"
PHASE_START=$(timer)

# Check if server already exists (idempotent)
if hcloud server describe "$SERVER_NAME" &>/dev/null; then
    warn "Server '$SERVER_NAME' already exists"
    SERVER_IP=$(hcloud server ip "$SERVER_NAME")
    SERVER_CREATED=true
else
    info "Creating server '$SERVER_NAME' ($SERVER_TYPE in $LOCATION)..."
    hcloud server create \
        --name "$SERVER_NAME" \
        --type "$SERVER_TYPE" \
        --location "$LOCATION" \
        --image "$IMAGE" \
        --ssh-key "$HCLOUD_SSH_KEY_NAME" \
        --label "project=crashlab" \
        --label "purpose=simulation"

    SERVER_CREATED=true
    SERVER_IP=$(hcloud server ip "$SERVER_NAME")
fi

ok "Server created: $SERVER_NAME ($SERVER_IP)"
info "Phase 1 took $(elapsed $PHASE_START)"

# ── Phase 2: Wait for SSH ───────────────────────────────────────────────────
phase "Phase 2: Wait for SSH"
PHASE_START=$(timer)

info "Waiting for SSH to become available..."
MAX_WAIT=120
WAITED=0
while ! ssh $SSH_OPTS "root@${SERVER_IP}" "echo ok" &>/dev/null; do
    if [[ $WAITED -ge $MAX_WAIT ]]; then
        err "SSH not available after ${MAX_WAIT}s"
        exit 1
    fi
    sleep 5
    WAITED=$((WAITED + 5))
    echo -ne "\r${DIM}  Waiting... ${WAITED}s${NC}"
done
echo ""
ok "SSH ready after ${WAITED}s"
info "Phase 2 took $(elapsed $PHASE_START)"

# ── Phase 3: Provision server ───────────────────────────────────────────────
phase "Phase 3: Provision Server"
PHASE_START=$(timer)

# Upload deploy key
info "Uploading deploy key..."
scp $SSH_OPTS "$DEPLOY_KEY_PATH" "root@${SERVER_IP}:/root/.ssh/crashlab-deploy"
ok "Deploy key uploaded"

# Upload cloud-init script
info "Uploading provisioning script..."
scp $SSH_OPTS "$SCRIPT_DIR/cloud-init.sh" "root@${SERVER_IP}:/root/cloud-init.sh"
ok "Provisioning script uploaded"

# Run provisioning
info "Running server provisioning (this takes a few minutes)..."
remote "chmod +x /root/cloud-init.sh && /root/cloud-init.sh" 2>&1 | while IFS= read -r line; do
    echo -e "  ${DIM}[remote]${NC} $line"
done
ok "Server provisioned"
info "Phase 3 took $(elapsed $PHASE_START)"

# ── Phase 4: Run simulations ───────────────────────────────────────────────
phase "Phase 4: Run Simulations ($SEEDS seeds × $HOUSEHOLDS households)"
PHASE_START=$(timer)

# Determine parallelism: cap at available cores
REMOTE_CORES=$(remote "nproc")
MAX_PARALLEL=$REMOTE_CORES
info "Remote server has $REMOTE_CORES cores"

# Create results directory on remote
remote "mkdir -p /root/beforeit-sim/results"

# Build the runner script on the remote
# This launches seeds in parallel batches
info "Launching $SEEDS simulation seeds (max $MAX_PARALLEL parallel)..."

# Generate the parallel runner on the remote
remote "cat > /root/run-seeds.sh << 'RUNNER_EOF'
#!/usr/bin/env bash
set -euo pipefail
export PATH=\"\$HOME/.juliaup/bin:\$PATH\"

SEEDS=\$1
HOUSEHOLDS=\$2
MAX_PARALLEL=\$3

cd /root/beforeit-sim
mkdir -p results

echo \"Starting \$SEEDS seeds with \$HOUSEHOLDS households (max \$MAX_PARALLEL parallel)\"

PIDS=()
RUNNING=0

for SEED in \$(seq 1 \$SEEDS); do
    # Wait if we're at max parallelism
    while [[ \$RUNNING -ge \$MAX_PARALLEL ]]; do
        # Wait for any child to finish
        for i in \"\${!PIDS[@]}\"; do
            if ! kill -0 \${PIDS[\$i]} 2>/dev/null; then
                wait \${PIDS[\$i]} || echo \"WARNING: Seed process \${PIDS[\$i]} exited with error\"
                unset 'PIDS[\$i]'
                RUNNING=\$((RUNNING - 1))
            fi
        done
        # Compact array
        PIDS=(\"\${PIDS[@]+\"\${PIDS[@]}\"}\")
        sleep 1
    done

    echo \"[$(date +%H:%M:%S)] Launching seed \$SEED / \$SEEDS\"
    julia --project=. src/cloud_runner.jl --seed \$SEED --households \$HOUSEHOLDS \
        > \"results/seed_\${SEED}.log\" 2>&1 &
    PIDS+=(\$!)
    RUNNING=\$((RUNNING + 1))
done

# Wait for all remaining
echo \"All seeds launched, waiting for completion...\"
FAILED=0
for pid in \"\${PIDS[@]+\"\${PIDS[@]}\"}\"; do
    if ! wait \$pid; then
        FAILED=\$((FAILED + 1))
    fi
done

TOTAL_RESULTS=\$(ls results/seed_*.json 2>/dev/null | wc -l || echo 0)
echo \"\"
echo \"Simulation complete: \$TOTAL_RESULTS result files, \$FAILED failures\"

if [[ \$FAILED -gt 0 ]]; then
    echo \"WARNING: \$FAILED seeds failed\"
    exit 1
fi
RUNNER_EOF
chmod +x /root/run-seeds.sh"

# Execute the runner
remote "bash /root/run-seeds.sh $SEEDS $HOUSEHOLDS $MAX_PARALLEL" 2>&1 | while IFS= read -r line; do
    echo -e "  ${DIM}[sim]${NC} $line"
done

ok "Simulations complete"
info "Phase 4 took $(elapsed $PHASE_START)"

# ── Phase 5: Collect results ────────────────────────────────────────────────
phase "Phase 5: Collect Results"
PHASE_START=$(timer)

TIMESTAMP=$(date +%Y%m%d-%H%M%S)
LOCAL_RESULTS="$RESULTS_BASE/${TIMESTAMP}"
mkdir -p "$LOCAL_RESULTS"

info "Downloading results to $LOCAL_RESULTS..."

# Download result files
scp $SSH_OPTS -r "root@${SERVER_IP}:/root/beforeit-sim/results/" "$LOCAL_RESULTS/" 2>/dev/null || true

# Download logs too
mkdir -p "$LOCAL_RESULTS/logs"
scp $SSH_OPTS "root@${SERVER_IP}:/root/beforeit-sim/results/seed_*.log" "$LOCAL_RESULTS/logs/" 2>/dev/null || true

RESULT_COUNT=$(find "$LOCAL_RESULTS" -name "*.json" 2>/dev/null | wc -l || echo 0)
LOG_COUNT=$(find "$LOCAL_RESULTS/logs" -name "*.log" 2>/dev/null | wc -l || echo 0)

ok "Downloaded $RESULT_COUNT result files, $LOG_COUNT log files"
ok "Results at: $LOCAL_RESULTS"
info "Phase 5 took $(elapsed $PHASE_START)"

# ── Phase 6: Server destruction handled by trap ────────────────────────────
phase "Phase 6: Done!"
ok "All phases complete. Server will be destroyed on exit."
info "Results: $LOCAL_RESULTS"
