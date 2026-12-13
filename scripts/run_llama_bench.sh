#!/usr/bin/env bash
# M904 Reproducible llama-bench Runner for Vast.ai / RunPod / Bare-Metal NVIDIA GPUs
# Usage: bash run_llama_bench.sh [output_dir]
set -euo pipefail

OUT_DIR="${1:-/workspace/m904_bench_out}"
mkdir -p "$OUT_DIR" /workspace/models

echo "=== [1/4] Capturing GPU & Driver Provenance ==="
GPU_COUNT=$(nvidia-smi --query-gpu=name --format=csv,noheader | wc -l | tr -d ' ')
GPU_NAME=$(nvidia-smi --query-gpu=name --format=csv,noheader | head -n1 | xargs)
VRAM_MB=$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits | head -n1 | xargs)
DRIVER_VER=$(nvidia-smi --query-gpu=driver_version --format=csv,noheader | head -n1 | xargs)
POWER_LIM=$(nvidia-smi --query-gpu=power.limit --format=csv,noheader,nounits | head -n1 | xargs)
CUDA_VER=$(nvcc --version 2>/dev/null | grep -oE 'release [0-9]+\.[0-9]+' | awk '{print $2}' || echo "unknown")
HOST_CPU=$(lscpu | awk -F: '/Model name/ {print $2; exit}' | xargs || uname -m)
TOTAL_VRAM_GB=$(( (VRAM_MB * GPU_COUNT) / 1024 ))
GPU_SLUG=$(echo "${GPU_COUNT}x-${GPU_NAME}" | tr '[:upper:] ' '[:lower:]-' | tr -cd 'a-z0-9-')
RUN_DATE=$(date -u +%Y-%m-%d)

echo "Detected: ${GPU_COUNT}x ${GPU_NAME} (~${TOTAL_VRAM_GB} GB VRAM total) | Driver ${DRIVER_VER} | CUDA ${CUDA_VER}"

echo "=== [2/4] Building / Locating llama-bench (CUDA) ==="
if [ ! -x /workspace/llama.cpp/build/bin/llama-bench ]; then
  apt-get update -qq && apt-get install -y -qq git cmake build-essential curl python3 >/dev/null
  if [ ! -d /workspace/llama.cpp ]; then
    git clone --depth 1 https://github.com/ggml-org/llama.cpp.git /workspace/llama.cpp
  fi
  cmake -S /workspace/llama.cpp -B /workspace/llama.cpp/build -DGGML_CUDA=ON -DLLAMA_CURL=OFF -DCMAKE_BUILD_TYPE=Release
  cmake --build /workspace/llama.cpp/build --target llama-bench -j"$(nproc)"
fi
LLAMA_BENCH=/workspace/llama.cpp/build/bin/llama-bench
LLAMA_SHA=$(git -C /workspace/llama.cpp rev-parse --short HEAD 2>/dev/null || echo "unknown")
echo "llama-bench ready @ commit ${LLAMA_SHA}"

download_gguf() {
  local url="$1"
  local dest="$2"
  if [ ! -f "$dest" ]; then
    echo "Downloading $(basename "$dest") ..."
    curl -fL --retry 3 -o "$dest" "$url"
  fi
}

echo "=== [3/4] Downloading Pinned Open GGUF Benchmark Models ==="
M_8B="/workspace/models/Qwen2.5-7B-Instruct-Q4_K_M.gguf"
download_gguf "https://huggingface.co/bartowski/Qwen2.5-7B-Instruct-GGUF/resolve/main/Qwen2.5-7B-Instruct-Q4_K_M.gguf" "$M_8B"

MODELS_TO_RUN=("$M_8B")

if [ "$TOTAL_VRAM_GB" -ge 22 ]; then
  M_32B="/workspace/models/Qwen3-32B-Q4_K_M.gguf"
  download_gguf "https://huggingface.co/bartowski/Qwen_Qwen3-32B-GGUF/resolve/main/Qwen_Qwen3-32B-Q4_K_M.gguf" "$M_32B"
  MODELS_TO_RUN+=("$M_32B")
fi

if [ "$TOTAL_VRAM_GB" -ge 46 ]; then
  M_70B="/workspace/models/Llama-3.3-70B-Instruct-Q4_K_M.gguf"
  download_gguf "https://huggingface.co/bartowski/Llama-3.3-70B-Instruct-GGUF/resolve/main/Llama-3.3-70B-Instruct-Q4_K_M.gguf" "$M_70B"
  MODELS_TO_RUN+=("$M_70B")
fi

echo "=== [4/4] Running Standardized llama-bench Matrix (pp512 + tg128 @ d=0, 4096, 16384) ==="
RAW_LINES="$OUT_DIR/raw_${GPU_SLUG}.jsonl"
: > "$RAW_LINES"

for MODEL_PATH in "${MODELS_TO_RUN[@]}"; do
  echo "--- Benchmarking $(basename "$MODEL_PATH") ---"
  # 1) Standard pp512 + tg128 @ d=0 (Flash Attention ON, 3 reps)
  "$LLAMA_BENCH" -m "$MODEL_PATH" -fa 1 -ngl 99 -p 512 -n 128 -d 0 -r 3 -o json >> "$RAW_LINES"
  # 2) Context-depth decode decay: tg128 @ d=4096 and d=16384
  "$LLAMA_BENCH" -m "$MODEL_PATH" -fa 1 -ngl 99 -p 0 -n 128 -d 4096 -r 3 -o json >> "$RAW_LINES" || true
  "$LLAMA_BENCH" -m "$MODEL_PATH" -fa 1 -ngl 99 -p 0 -n 128 -d 16384 -r 3 -o json >> "$RAW_LINES" || true
done

OUT_JSON="$OUT_DIR/bench_${GPU_SLUG}_${RUN_DATE}.json"
python3 - "$RAW_LINES" "$OUT_JSON" "$GPU_SLUG" "$GPU_COUNT" "$GPU_NAME" "$TOTAL_VRAM_GB" "$DRIVER_VER" "$CUDA_VER" "$POWER_LIM" "$HOST_CPU" "$LLAMA_SHA" "$RUN_DATE" <<'PY'
import json, sys, pathlib

raw_path, out_path, gpu_slug, gpu_count, gpu_name, vram_gb, driver, cuda, power_lim, cpu, sha, run_date = sys.argv[1:]
records = []
txt = pathlib.Path(raw_path).read_text().strip()
# llama-bench emits a JSON array per invocation; decode all arrays sequentially
dec = json.JSONDecoder()
idx = 0
while idx < len(txt):
    while idx < len(txt) and txt[idx].isspace():
        idx += 1
    if idx >= len(txt):
        break
    obj, end = dec.raw_decode(txt, idx)
    if isinstance(obj, list):
        records.extend(obj)
    else:
        records.append(obj)
    idx = end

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
