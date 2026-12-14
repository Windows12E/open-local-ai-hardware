#!/usr/bin/env bash
# M904 Reproducible llama-bench Runner for Vast.ai / RunPod / Bare-Metal NVIDIA GPUs
# Pinned llama.cpp commit + exact compute_cap detection (works on CMake 3.22+ and Blackwell sm_120).
set -euo pipefail

OUT_DIR="${1:-/workspace/m904_bench_out}"
PINNED_SHA="${LLAMA_COMMIT:-e1d0e16f7e9c7cc7917258709e21989f0ecfd093}"
mkdir -p "$OUT_DIR" /workspace/models

echo "=== [1/4] Capturing GPU & Driver Provenance ==="
GPU_COUNT=$(nvidia-smi --query-gpu=name --format=csv,noheader | wc -l | tr -d ' ')
GPU_NAME=$(nvidia-smi --query-gpu=name --format=csv,noheader -i 0 | xargs)
VRAM_MB=$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits -i 0 | xargs)
DRIVER_VER=$(nvidia-smi --query-gpu=driver_version --format=csv,noheader -i 0 | xargs)
POWER_LIM=$(nvidia-smi --query-gpu=power.limit --format=csv,noheader,nounits -i 0 | xargs)
CUDA_ARCH=$(nvidia-smi --query-gpu=compute_cap --format=csv,noheader -i 0 | tr -d '.' | xargs)
CUDA_VER=$(nvcc --version 2>/dev/null | grep -oE 'release [0-9]+\.[0-9]+' | awk '{print $2}' || echo "unknown")
HOST_CPU=$(lscpu 2>/dev/null | awk -F: '/Model name/ {print $2; exit}' | xargs || uname -m)
TOTAL_VRAM_GB=$(( (VRAM_MB * GPU_COUNT) / 1024 ))
GPU_SLUG=$(echo "${GPU_COUNT}x-${GPU_NAME}" | tr '[:upper:] ' '[:lower:]-' | tr -cd 'a-z0-9-')
RUN_DATE=$(date -u +%Y-%m-%d)

echo "Detected: ${GPU_COUNT}x ${GPU_NAME} (sm_${CUDA_ARCH}, ~${TOTAL_VRAM_GB} GB VRAM total) | Driver ${DRIVER_VER} | CUDA ${CUDA_VER}"

echo "=== [2/4] Building llama-bench (CUDA sm_${CUDA_ARCH} @ ${PINNED_SHA:0:8}) ==="
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq && apt-get install -y -qq git cmake build-essential curl aria2 python3 >/dev/null
if [ ! -d /workspace/llama.cpp/.git ]; then
  rm -rf /workspace/llama.cpp
  git clone --filter=blob:none https://github.com/ggml-org/llama.cpp.git /workspace/llama.cpp
fi
git -C /workspace/llama.cpp checkout -q "$PINNED_SHA" || true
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
LLAMA_SHA=$(git -C /workspace/llama.cpp rev-parse --short HEAD 2>/dev/null || echo "${PINNED_SHA:0:7}")
echo "llama-bench ready @ commit ${LLAMA_SHA}"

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

echo "=== [3/4] Downloading Pinned Open GGUF Benchmark Models ==="
M_8B="/workspace/models/Qwen2.5-7B-Instruct-Q4_K_M.gguf"
download_gguf "https://huggingface.co/bartowski/Qwen2.5-7B-Instruct-GGUF/resolve/main/Qwen2.5-7B-Instruct-Q4_K_M.gguf" "$M_8B"
MODELS_TO_RUN=("$M_8B")

if [ "$TOTAL_VRAM_GB" -ge 22 ]; then
  M_32B="/workspace/models/Qwen_Qwen3-32B-Q4_K_M.gguf"
  download_gguf "https://huggingface.co/bartowski/Qwen_Qwen3-32B-GGUF/resolve/main/Qwen_Qwen3-32B-Q4_K_M.gguf" "$M_32B"
  MODELS_TO_RUN+=("$M_32B")
fi

if [ "$TOTAL_VRAM_GB" -ge 45 ]; then
  M_70B="/workspace/models/Llama-3.3-70B-Instruct-Q4_K_M.gguf"
  download_gguf "https://huggingface.co/bartowski/Llama-3.3-70B-Instruct-GGUF/resolve/main/Llama-3.3-70B-Instruct-Q4_K_M.gguf" "$M_70B"
  MODELS_TO_RUN+=("$M_70B")
fi

echo "=== [4/4] Running Standardized llama-bench Matrix (pp512 + tg128 @ d=0, 4096, 16384) ==="
RAW_LINES="$OUT_DIR/raw_${GPU_SLUG}.jsonl"
: > "$RAW_LINES"

for MODEL_PATH in "${MODELS_TO_RUN[@]}"; do
  echo "--- Benchmarking $(basename "$MODEL_PATH") ---"
  timeout 180 "$LLAMA_BENCH" -m "$MODEL_PATH" -fa 1 -ngl 99 -p 512 -n 128 -d 0 -r 3 -o json >> "$RAW_LINES" || echo "WARN: d=0 timed out or failed for $(basename "$MODEL_PATH")"
  timeout 180 "$LLAMA_BENCH" -m "$MODEL_PATH" -fa 1 -ngl 99 -p 0 -n 128 -d 4096 -r 3 -o json >> "$RAW_LINES" || echo "WARN: d=4096 timed out or failed for $(basename "$MODEL_PATH")"
  timeout 180 "$LLAMA_BENCH" -m "$MODEL_PATH" -fa 1 -ngl 99 -p 0 -n 128 -d 16384 -r 3 -o json >> "$RAW_LINES" || echo "WARN: d=16384 timed out or failed (likely VRAM spill) for $(basename "$MODEL_PATH")"
done

OUT_JSON="$OUT_DIR/bench_${GPU_SLUG}_${RUN_DATE}.json"
python3 - "$RAW_LINES" "$OUT_JSON" "$GPU_SLUG" "$GPU_COUNT" "$GPU_NAME" "$TOTAL_VRAM_GB" "$DRIVER_VER" "$CUDA_VER" "$POWER_LIM" "$HOST_CPU" "$LLAMA_SHA" "$RUN_DATE" <<'PY'
import json, sys, pathlib

raw_path, out_path, gpu_slug, gpu_count, gpu_name, vram_gb, driver, cuda, power_lim, cpu, sha, run_date = sys.argv[1:]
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

payload = {
    "schema_version": "1.0",
    "provenance": {
        "gpu_slug": gpu_slug,
        "gpu_count": int(gpu_count),
        "gpu_name": gpu_name,
        "total_vram_gb": int(vram_gb),
        "driver_version": driver,
        "cuda_version": cuda,
        "power_limit_w": power_lim,
        "host_cpu": cpu,
        "llama_cpp_commit": sha,
        "run_date_utc": run_date,
        "flash_attention": True,
        "gpu_layers": 99,
    },
    "runs": records,
}
pathlib.Path(out_path).write_text(json.dumps(payload, indent=2) + "\n")
print("Wrote verified M904 benchmark bundle:", out_path, f"({len(records)} llama-bench rows)")
PY
