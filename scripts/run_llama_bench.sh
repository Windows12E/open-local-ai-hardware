#!/usr/bin/env bash
# M904 Reproducible llama-bench Runner (v2 — Hardened Provenance + KV-Cache & Split-Mode Studies)
# - Pinned llama.cpp commit SHA (strict checkout — aborts on failure)
# - Immutable Hugging Face commit SHAs for GGUF benchmark models
# - Captures GPU topology (nvidia-smi topo -m), power limit, max clocks, driver, CUDA, host CPU
# - Records explicit OOM / timeout failures in failed_runs[] instead of silently skipping
# - Aborts with exit 1 if zero valid llama-bench rows are parsed
set -euo pipefail

OUT_DIR="${1:-/workspace/m904_bench_out}"
PINNED_SHA="${LLAMA_COMMIT:-e1d0e16f7e9c7cc7917258709e21989f0ecfd093}"
STUDY_MODE="${M904_STUDY_MODE:-full}" # standard | full (adds KV-quant + dual-GPU layer-vs-row)
mkdir -p "$OUT_DIR" /workspace/models

# Immutable Hugging Face model revisions
SHA_7B="8911e8a47f92bac19d6f5c64a2e2095bd2f7d031"
SHA_32B="533fbb1ae5f2ce96c9171acc169e1f68f9352eca"
SHA_70B="b6c5c9f176f3279204034e1d16d393105e95cb88"

echo "=== [1/4] Capturing GPU, Topology & Driver Provenance ==="
GPU_COUNT=$(nvidia-smi --query-gpu=name --format=csv,noheader | wc -l | tr -d ' ')
GPU_NAME=$(nvidia-smi --query-gpu=name --format=csv,noheader -i 0 | xargs)
VRAM_MB=$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits -i 0 | xargs)
DRIVER_VER=$(nvidia-smi --query-gpu=driver_version --format=csv,noheader -i 0 | xargs)
POWER_LIM=$(nvidia-smi --query-gpu=power.limit --format=csv,noheader,nounits -i 0 | xargs)
MAX_GR_CLK=$(nvidia-smi --query-gpu=clocks.max.gr --format=csv,noheader,nounits -i 0 | xargs || echo "unknown")
CUDA_ARCH=$(nvidia-smi --query-gpu=compute_cap --format=csv,noheader -i 0 | tr -d '.' | xargs)
CUDA_VER=$(nvcc --version 2>/dev/null | grep -oE 'release [0-9]+\.[0-9]+' | awk '{print $2}' || echo "unknown")
HOST_CPU=$(lscpu 2>/dev/null | awk -F: '/Model name/ {print $2; exit}' | xargs || uname -m)
TOPO_FILE="$OUT_DIR/topo.txt"
nvidia-smi topo -m > "$TOPO_FILE" 2>&1 || echo "unavailable" > "$TOPO_FILE"
TOTAL_VRAM_GB=$(( (VRAM_MB * GPU_COUNT) / 1024 ))
GPU_SLUG=$(echo "${GPU_COUNT}x-${GPU_NAME}" | tr '[:upper:] ' '[:lower:]-' | tr -cd 'a-z0-9-')
RUN_DATE=$(date -u +%Y-%m-%d)

echo "Detected: ${GPU_COUNT}x ${GPU_NAME} (sm_${CUDA_ARCH}, ~${TOTAL_VRAM_GB} GB VRAM, ${POWER_LIM}W, ${MAX_GR_CLK} MHz) | Driver ${DRIVER_VER} | CUDA ${CUDA_VER}"

echo "=== [2/4] Building llama-bench (CUDA sm_${CUDA_ARCH} @ ${PINNED_SHA:0:9}) ==="
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq && apt-get install -y -qq git cmake build-essential curl aria2 python3 >/dev/null
if [ ! -d /workspace/llama.cpp/.git ]; then
  rm -rf /workspace/llama.cpp
  git clone --filter=blob:none https://github.com/ggml-org/llama.cpp.git /workspace/llama.cpp
fi
git -C /workspace/llama.cpp fetch --depth 1 origin "$PINNED_SHA" 2>/dev/null || true
git -C /workspace/llama.cpp checkout --force "$PINNED_SHA"
ACTUAL_FULL_SHA=$(git -C /workspace/llama.cpp rev-parse HEAD)
if [ "$ACTUAL_FULL_SHA" != "$PINNED_SHA" ]; then
  echo "ERROR: Expected commit $PINNED_SHA, got $ACTUAL_FULL_SHA" >&2
  exit 1
fi
rm -rf /workspace/llama.cpp/build
cmake -S /workspace/llama.cpp -B /workspace/llama.cpp/build \
  -DGGML_CUDA=ON \
  -DCMAKE_CUDA_ARCHITECTURES="${CUDA_ARCH}" \
  -DLLAMA_CURL=OFF \
  -DCMAKE_BUILD_TYPE=Release
BUILD_JOBS=$(nproc)
if [ "$BUILD_JOBS" -gt 16 ]; then BUILD_JOBS=16; fi
cmake --build /workspace/llama.cpp/build --target llama-bench -j"$BUILD_JOBS"

LLAMA_BENCH=/workspace/llama.cpp/build/bin/llama-bench
LLAMA_SHA=$(git -C /workspace/llama.cpp rev-parse --short HEAD)
echo "llama-bench ready @ exact commit ${LLAMA_SHA}"

download_gguf() {
  local url="$1"
  local dest="$2"
  local fname
  fname=$(basename "$dest")
  if [ ! -f "$dest" ]; then
    echo "Downloading ${fname} ..."
    aria2c -x 8 -s 8 -k 4M --retry-wait=3 --max-tries=5 --console-log-level=error -d /workspace/models -o "$fname" "$url" \
      || curl -fL --retry 3 -o "$dest" "$url"
  fi
}

echo "=== [3/4] Downloading Pinned Immutable GGUF Benchmark Models ==="
M_7B="/workspace/models/Qwen2.5-7B-Instruct-Q4_K_M.gguf"
download_gguf "https://huggingface.co/bartowski/Qwen2.5-7B-Instruct-GGUF/resolve/${SHA_7B}/Qwen2.5-7B-Instruct-Q4_K_M.gguf" "$M_7B"
MODELS_TO_RUN=("$M_7B")

M_32B=""
if [ "$TOTAL_VRAM_GB" -ge 22 ]; then
  M_32B="/workspace/models/Qwen_Qwen3-32B-Q4_K_M.gguf"
  download_gguf "https://huggingface.co/bartowski/Qwen_Qwen3-32B-GGUF/resolve/${SHA_32B}/Qwen_Qwen3-32B-Q4_K_M.gguf" "$M_32B"
  MODELS_TO_RUN+=("$M_32B")
fi

M_70B=""
if [ "$TOTAL_VRAM_GB" -ge 45 ]; then
  M_70B="/workspace/models/Llama-3.3-70B-Instruct-Q4_K_M.gguf"
  download_gguf "https://huggingface.co/bartowski/Llama-3.3-70B-Instruct-GGUF/resolve/${SHA_70B}/Llama-3.3-70B-Instruct-Q4_K_M.gguf" "$M_70B"
  MODELS_TO_RUN+=("$M_70B")
fi

echo "=== [4/4] Running Standardized llama-bench Matrix (${STUDY_MODE}) ==="
RAW_LINES="$OUT_DIR/raw_${GPU_SLUG}.jsonl"
FAIL_LINES="$OUT_DIR/fail_${GPU_SLUG}.jsonl"
: > "$RAW_LINES"
: > "$FAIL_LINES"

run_case() {
  local label="$1"
  local model="$2"
  shift 2
  local err_f="$OUT_DIR/last_err.txt"
  local out_f="$OUT_DIR/last_out.json"
  : > "$err_f"
  : > "$out_f"
  local rc=0
  timeout 120 "$LLAMA_BENCH" -m "$model" "$@" -r 3 -o json > "$out_f" 2> "$err_f" || rc=$?
  if [ "$rc" -eq 0 ] && [ -s "$out_f" ]; then
    cat "$out_f" >> "$RAW_LINES"
    echo "" >> "$RAW_LINES"
  else
    local reason="exit_${rc}"
    if [ "$rc" -eq 124 ]; then
      reason="timeout_120s_possible_pcie_spill"
    elif grep -qiE "out of memory|cudaMalloc|failed to allocate" "$err_f"; then
      reason="cuda_oom"
    fi
    echo "RECORDED FAILURE [${label}]: ${reason}"
    python3 - "$FAIL_LINES" "$label" "$(basename "$model")" "$reason" "$rc" "$err_f" "$*" <<'PY'
import json, pathlib, sys
fp, label, model, reason, rc, err_f, args_s = sys.argv[1:]
err_tail = pathlib.Path(err_f).read_text(errors="ignore").strip().splitlines()[-4:]
rec = {"label": label, "model": model, "reason": reason, "exit_code": int(rc), "args": args_s, "stderr_tail": " | ".join(err_tail)}
with open(fp, "a", encoding="utf-8") as f:
    f.write(json.dumps(rec) + "\n")
PY
  fi
}

# Standard baseline matrix (F16 KV, layer split default)
for MODEL_PATH in "${MODELS_TO_RUN[@]}"; do
  mbase=$(basename "$MODEL_PATH")
  echo "--- Standard Matrix: ${mbase} ---"
  run_case "std:${mbase}:d0" "$MODEL_PATH" -fa 1 -ngl 99 -sm layer -ctk f16 -ctv f16 -p 512 -n 128 -d 0
  run_case "std:${mbase}:d4096" "$MODEL_PATH" -fa 1 -ngl 99 -sm layer -ctk f16 -ctv f16 -p 0 -n 128 -d 4096
  run_case "std:${mbase}:d16384" "$MODEL_PATH" -fa 1 -ngl 99 -sm layer -ctk f16 -ctv f16 -p 0 -n 128 -d 16384
done

# Study #1: 24 GB Consumer KV-Cache Quantization Cliff (F16 vs Q8_0 vs Q4_0 @ 0/4K/16K/32K on Qwen3-32B)
if [ "$STUDY_MODE" = "full" ] && [ -n "$M_32B" ] && [ "$GPU_COUNT" -eq 1 ] && [ "$TOTAL_VRAM_GB" -le 34 ]; then
  echo "--- Study #1: KV-Cache Quantization Cliff on Qwen3-32B ---"
  run_case "kv:f16:d32768" "$M_32B" -fa 1 -ngl 99 -sm layer -ctk f16 -ctv f16 -p 0 -n 128 -d 32768
  for KVQ in q8_0 q4_0; do
    run_case "kv:${KVQ}:d0" "$M_32B" -fa 1 -ngl 99 -sm layer -ctk "$KVQ" -ctv "$KVQ" -p 512 -n 128 -d 0
    run_case "kv:${KVQ}:d4096" "$M_32B" -fa 1 -ngl 99 -sm layer -ctk "$KVQ" -ctv "$KVQ" -p 0 -n 128 -d 4096
    run_case "kv:${KVQ}:d16384" "$M_32B" -fa 1 -ngl 99 -sm layer -ctk "$KVQ" -ctv "$KVQ" -p 0 -n 128 -d 16384
    run_case "kv:${KVQ}:d32768" "$M_32B" -fa 1 -ngl 99 -sm layer -ctk "$KVQ" -ctv "$KVQ" -p 0 -n 128 -d 32768
  done
fi

# Study #2: Controlled Multi-GPU Split Study (-sm row vs -sm layer on 32B & 70B)
if [ "$STUDY_MODE" = "full" ] && [ "$GPU_COUNT" -ge 2 ]; then
  echo "--- Study #2: Controlled Dual-GPU Row Split (-sm row) vs Layer Split (-sm layer) ---"
  for MODEL_PATH in "$M_32B" "$M_70B"; do
    [ -z "$MODEL_PATH" ] && continue
    mbase=$(basename "$MODEL_PATH")
    run_case "row:${mbase}:d0" "$MODEL_PATH" -fa 1 -ngl 99 -sm row -ctk f16 -ctv f16 -p 512 -n 128 -d 0
    run_case "row:${mbase}:d4096" "$MODEL_PATH" -fa 1 -ngl 99 -sm row -ctk f16 -ctv f16 -p 0 -n 128 -d 4096
    run_case "row:${mbase}:d16384" "$MODEL_PATH" -fa 1 -ngl 99 -sm row -ctk f16 -ctv f16 -p 0 -n 128 -d 16384
  done
fi

OUT_JSON="$OUT_DIR/bench_${GPU_SLUG}_${RUN_DATE}.json"
python3 - "$RAW_LINES" "$FAIL_LINES" "$TOPO_FILE" "$OUT_JSON" "$GPU_SLUG" "$GPU_COUNT" "$GPU_NAME" "$TOTAL_VRAM_GB" "$DRIVER_VER" "$CUDA_VER" "$POWER_LIM" "$MAX_GR_CLK" "$HOST_CPU" "$LLAMA_SHA" "$ACTUAL_FULL_SHA" "$RUN_DATE" "$SHA_7B" "$SHA_32B" "$SHA_70B" <<'PY'
import json, sys, pathlib

(raw_path, fail_path, topo_path, out_path, gpu_slug, gpu_count, gpu_name,
 vram_gb, driver, cuda, power_lim, max_clk, cpu, sha, full_sha, run_date,
 sha_7b, sha_32b, sha_70b) = sys.argv[1:]

records = []
txt = pathlib.Path(raw_path).read_text(errors="ignore").strip()
dec = json.JSONDecoder()
idx = 0
while idx < len(txt):
    while idx < len(txt) and txt[idx] not in '[{':
        idx += 1
    if idx >= len(txt):
        break
    try:
        obj, end = dec.raw_decode(txt, idx)
        if isinstance(obj, list):
            records.extend(obj)
        elif isinstance(obj, dict):
            records.append(obj)
        idx = end
    except Exception:
        idx += 1

if len(records) == 0:
    print("ERROR: Zero valid llama-bench rows parsed — aborting.", file=sys.stderr)
    sys.exit(1)

failed = []
if pathlib.Path(fail_path).exists():
    for line in pathlib.Path(fail_path).read_text(errors="ignore").splitlines():
        if line.strip():
            failed.append(json.loads(line))

payload = {
    "schema_version": "1.1",
    "provenance": {
        "gpu_slug": gpu_slug,
        "gpu_count": int(gpu_count),
        "gpu_name": gpu_name,
        "total_vram_gb": int(vram_gb),
        "driver_version": driver,
        "cuda_version": cuda,
        "power_limit_w": power_lim,
        "max_graphics_clock_mhz": max_clk,
        "host_cpu": cpu,
        "topology": pathlib.Path(topo_path).read_text(errors="ignore").strip(),
        "llama_cpp_commit": sha,
        "llama_cpp_commit_full": full_sha,
        "model_revisions": {
            "Qwen2.5-7B-Instruct-Q4_K_M.gguf": sha_7b,
            "Qwen_Qwen3-32B-Q4_K_M.gguf": sha_32b,
            "Llama-3.3-70B-Instruct-Q4_K_M.gguf": sha_70b,
        },
        "run_date_utc": run_date,
        "flash_attention": True,
        "gpu_layers": 99,
    },
    "runs": records,
    "failed_runs": failed,
}
pathlib.Path(out_path).write_text(json.dumps(payload, indent=2) + "\n")
print(f"Wrote verified M904 benchmark bundle: {out_path} ({len(records)} rows, {len(failed)} recorded failures)")
PY
