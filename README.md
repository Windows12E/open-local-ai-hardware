# Open Local AI Hardware & Home GPU Dataset

> Machine-readable JSON, CSV & Markdown spec benchmark tracking **30 shipping and upcoming local LLM mini-PCs, unified-memory workstations, and home GPUs**. Updated **2026-12-21**.

**Interactive tools:**
- [Universal Hugging Face `config.json` Fit Checker](https://m904.com/run/) — paste any HF repo to check VRAM, KV cache & decode tok/s across 30 systems
- [Local Hardware vs Cloud API Break-Even Calculator](https://m904.com/break-even/) · [Open `llama-bench` Suite](https://m904.com/benchmarks/) · [Measured Results Archive](https://m904.com/result/)
- [Live Lab Bench Directory](https://m904.com/) · [4-Way Compare](https://m904.com/compare/) · [2027 Upcoming GPUs](https://m904.com/releases/2027/) · [Methodology](https://m904.com/methodology/)
- Model hardware guides: [DeepSeek-V4.1-Flash 552B](https://m904.com/models/deepseek-v41-flash/) · [DeepSeek R1 671B](https://m904.com/models/deepseek-r1/) · [Mistral 5 Nano 95B](https://m904.com/models/mistral-5-nano/) · [Qwen4-35B-A3B](https://m904.com/models/qwen4-35b-a3b/) · [Qwen3-235B MoE](https://m904.com/models/qwen3-235b/) · [Llama 4 Scout 109B](https://m904.com/models/llama-4-scout/) · [Llama 70B](https://m904.com/models/llama-70b/) · [Qwen3-32B](https://m904.com/models/qwen3-32b/)

## Quick Hardware Benchmark Table (Sorted by Memory Bandwidth)

| System | Maker | Status | VRAM / Unified RAM | Bandwidth | Price | $/GB | TDP | LLM Tier |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| [Tinybox v2 (4× RTX 5090 / 128GB)](https://m904.com/unit/tinybox-v2-5090/) | tiny corp | Pre-Order (Early 2027) | **128 GB** (128 GB GDDR7 (4×32 GB)) | **7,168 GB/s** | $25,000 | $195/GB | 1800 W | 1,792 GB/s/card (-sm layer) · 7.1 TB/s agg. (TP=4) |
| [NVIDIA DGX Station (GB300)](https://m904.com/unit/nvidia-dgx-station-gb300/) | NVIDIA | Pre-Order (2026–Q1 2027) | **748 GB** (748 GB Coherent (252GB HBM3e + 496GB LPDDR5X)) | **7,100 GB/s** | $85,000–$100,000+ | $114/GB | 1600 W | ≤235 GB HBM3e Tier · 671B Hybrid Tier |
| [NVIDIA GeForce RTX 6090 (Rubin)](https://m904.com/unit/nvidia-rtx-6090/) | NVIDIA | Prototype (Late 2027 (Est.)) | **48 GB** (32–48 GB GDDR7 (Est.)) | **2,300 GB/s** | $2,199–$2,499 (Est.) | $45.8/GB | 600 W | 70B Q4 ~55+ tok/s (Est.) |
| [Tenstorrent Blackhole QuietBox](https://m904.com/unit/tenstorrent-blackhole-quietbox/) | Tenstorrent | Shipping (Q2 2026) | **128 GB** (128 GB GDDR6 (4×32 GB)) | **2,048 GB/s** | $9,999 | $78.1/GB | 1200 W | 70B Q4 ~15–45 tok/s (mesh TP) · Open RISC-V |
| [NVIDIA RTX PRO 6000 Blackwell (96GB)](https://m904.com/unit/nvidia-rtx-pro-6000-blackwell/) | NVIDIA | Shipping (May 2025) | **96 GB** (96 GB ECC GDDR7) | **1,792 GB/s** | $16,000 | $167/GB | 600 W | 70B Q4 24.9 tok/s (measured) · 32B 53.3 tok/s |
| [NVIDIA GeForce RTX 5090 (32GB)](https://m904.com/unit/nvidia-rtx-5090/) | NVIDIA | Shipping (Jan 2025) | **32 GB** (32 GB GDDR7) | **1,792 GB/s** | $6,995 ($1,999 MSRP) | $219/GB | 575 W | 32B Q4 71.1 tok/s (measured) · 7B 292.6 tok/s |
| [Apple Mac Studio (M5 Ultra 512GB)](https://m904.com/unit/apple-mac-studio-m5-ultra/) | Apple | Shipping (Sep 2026) | **512 GB** (512 GB Unified Memory (SKU)) | **1,200 GB/s** | $22,299 (512GB) | $43.6/GB | 270 W | 70B Q4 ~21 tok/s est. · 671B MoE |
| [NVIDIA GeForce RTX 4090 (24GB)](https://m904.com/unit/nvidia-rtx-4090/) | NVIDIA | Shipping (Oct 2022) | **24 GB** (24 GB GDDR6X (384-bit)) | **1,008 GB/s** | $1,550–$1,800 (Used) | $64.6/GB | 450 W | 32B Q4 ~48 tok/s · 2× = 70B Q4 |
| [NVIDIA GeForce RTX 5080 (16GB)](https://m904.com/unit/nvidia-rtx-5080/) | NVIDIA | Shipping (Jan 2025) | **16 GB** (16 GB GDDR7 (256-bit)) | **960 GB/s** | $2,099 ($999 MSRP) | $131/GB | 360 W | 14B–24B Q4 ~75–110 tok/s |
| [NVIDIA GeForce RTX 3090 (24GB)](https://m904.com/unit/nvidia-rtx-3090/) | NVIDIA | Shipping (Sep 2020) | **24 GB** (24 GB GDDR6X (384-bit)) | **936 GB/s** | $650–$750 (Used) | $27.1/GB | 350 W | 32B Q4 ~42 tok/s · 2× = 70B ~24 tok/s |
| [Intel Arc Pro B60 Dual (48GB)](https://m904.com/unit/intel-arc-pro-b60-dual-48gb/) | Intel | Shipping (2026) | **48 GB** (48 GB GDDR6 (2×24 GB)) | **912 GB/s** | $1,500–$2,150 | $31.3/GB | 400 W | 70B Q4 ~10 tok/s (-sm layer) · 32B ~20 tok/s |
| [Apple Mac Studio (M3 Ultra 512GB)](https://m904.com/unit/apple-mac-studio-m3-ultra/) | Apple | Shipping (Mar 2025) | **512 GB** (512 GB Unified Memory (SKU)) | **819 GB/s** | $8,999 (512GB) | $17.6/GB | 250 W | 70B Q4 ~14 tok/s est. · 671B MoE |
| [Intel Crescent Island (160GB Xe3P)](https://m904.com/unit/intel-crescent-island-gpu/) | Intel | Prototype (H2 2027) | **160 GB** (160 GB LPDDR5X On-Card) | **650 GB/s** | $3,500–$5,000 (Est.) | $21.9/GB | 300 W | 120B–235B MoE Single-Card |
| [AMD Radeon AI PRO R9700 (32GB)](https://m904.com/unit/amd-radeon-ai-pro-r9700/) | AMD | Shipping (Oct 2025) | **32 GB** (32 GB GDDR6 (256-bit)) | **640 GB/s** | $1,299 | $40.6/GB | 300 W | 32B Q4 ~36 tok/s · 4× = 128 GB |
| [Apple Mac Studio (M5 Max 128GB)](https://m904.com/unit/apple-mac-studio-m5-max/) | Apple | Shipping (Sep 2026) | **128 GB** (128 GB Unified Memory (36/48/64/128 GB CTO)) | **614 GB/s** | $5,099 (128GB) | $39.8/GB | 200 W | 70B Q4 ~10–14 tok/s · 32B ~22–28 tok/s |
| [Apple MacBook Pro (M5 Max 128GB)](https://m904.com/unit/apple-macbook-pro-m5-max/) | Apple | Shipping (Aug 2026) | **128 GB** (128 GB Unified Memory) | **614 GB/s** | $4,699 | $36.7/GB | 110 W | 70B Q4 ~15 tok/s · 32B ~32 tok/s |
| [Apple Mac Studio (M4 Max 128GB)](https://m904.com/unit/apple-mac-studio-m4-max/) | Apple | Shipping (Mar 2025) | **128 GB** (128 GB Unified Memory) | **546 GB/s** | $3,479 (refurb 128GB) | $27.2/GB | 145 W | 70B Q4 ~9–13 tok/s · 32B ~20–26 tok/s |
| [Apple Mac mini (M5 Pro 64GB)](https://m904.com/unit/apple-mac-mini-m5-pro/) | Apple | Shipping (Sep 2026) | **64 GB** (64 GB Unified Memory (24/48/64 GB CTO)) | **307 GB/s** | $3,199 (64GB) | $50.0/GB | 155 W | 32B Q4 ~11–14 tok/s · Qwen4-35B-A3B ~65+ tok/s |
| [AMD Gorgon Halo 192GB (PRO 495 / Z2 Mini G3a)](https://m904.com/unit/amd-gorgon-halo-192gb/) | AMD | Pre-Order (Nov 2026–Feb 2027) | **192 GB** (192 GB Unified LPDDR5X-8533/8000) | **273 GB/s** | $6,799 (192GB) | $35.4/GB | 120 W | 70B Q8 · 235B MoE Q4 Local |
| [NVIDIA DGX Spark](https://m904.com/unit/nvidia-dgx-spark/) | NVIDIA | Shipping (Oct 2025) | **128 GB** (128 GB Unified LPDDR5X) | **273 GB/s** | $6,950 (128GB) | $54.3/GB | 170 W | 70B Q4 ~7 tok/s · 200B FP4 |
| [ASUS Ascent GX10](https://m904.com/unit/asus-ascent-gx10/) | ASUS | Shipping (Nov 2025) | **128 GB** (128 GB Unified LPDDR5X) | **273 GB/s** | $6,950 (128GB) | $54.3/GB | 170 W | 70B Q4 ~7 tok/s · 200B FP4 |
| [Dell Pro Max with GB10](https://m904.com/unit/dell-pro-max-gb10/) | Dell | Shipping (Dec 2025) | **128 GB** (128 GB Unified LPDDR5X) | **273 GB/s** | $6,950 (128GB) | $54.3/GB | 170 W | 70B Q4 ~7 tok/s · 200B FP4 |
| [NVIDIA Jetson AGX Thor Dev Kit](https://m904.com/unit/nvidia-jetson-agx-thor/) | NVIDIA | Shipping (2026) | **128 GB** (128 GB Unified LPDDR5X) | **273 GB/s** | $5,499 | $43.0/GB | 130 W | Real-Time VLA · 70B Q4 ~8 tok/s |
| [Apple Mac mini (M4 Pro 64GB)](https://m904.com/unit/apple-mac-mini-m4-pro/) | Apple | Shipping (Nov 2024) | **64 GB** (64 GB Unified Memory) | **273 GB/s** | $2,199 (orig. / clearance) | $34.4/GB | 75 W | 32B Q4 ~13 tok/s · 70B Q4 ~6.5 tok/s |
| [Framework Desktop (Strix Halo 128GB)](https://m904.com/unit/framework-desktop-strix-halo/) | Framework | Shipping (Aug 2025) | **128 GB** (128 GB Unified LPDDR5X-8000) | **256 GB/s** | $3,449 (128GB) | $26.9/GB | 120 W | 70B Q4 ~6.5 tok/s · 32B ~14 tok/s |
| [GMKtec EVO-X2 (128GB)](https://m904.com/unit/gmktec-evo-x2/) | GMKtec | Shipping (May 2025) | **128 GB** (128 GB Unified LPDDR5X-8000) | **256 GB/s** | $3,499 (128GB) | $27.3/GB | 140 W | 70B Q4 ~6.5 tok/s · MoE 30B ~45 tok/s |
| [HP Z2 Mini G1a (128GB)](https://m904.com/unit/hp-z2-mini-g1a/) | HP | Shipping (Jun 2025) | **128 GB** (128 GB Unified LPDDR5X-8000) | **256 GB/s** | $2,599+ | $20.3/GB | 120 W | 70B Q4 ~6.5 tok/s · 32B ~14 tok/s |
| [ASUS ROG Flow Z13 (128GB Strix Halo)](https://m904.com/unit/asus-rog-flow-z13-128gb/) | ASUS | Shipping (Mar 2025) | **128 GB** (128 GB Unified LPDDR5X-8000) | **256 GB/s** | $2,799 | $21.9/GB | 80 W | 70B Q4 ~6 tok/s · MoE 30B ~40 tok/s |
| [NVIDIA Jetson Orin Nano Super](https://m904.com/unit/nvidia-jetson-orin-nano-super/) | NVIDIA | Shipping (Dec 2024) | **8 GB** (8 GB Unified LPDDR5) | **102 GB/s** | $399 | $49.9/GB | 25 W | 3B–8B Q4 ~15–28 tok/s · Vision |
| [Raspberry Pi 5 + AI HAT+ 2 (40 TOPS)](https://m904.com/unit/raspberry-pi-5-ai-hat/) | Raspberry Pi | Shipping (Jan 2026) | **16 GB** (16 GB Host + 8 GB NPU RAM) | **34 GB/s** | $210 | $13.1/GB | 15 W | 1.5B–7B Q4 Edge · 40 TOPS Vision |

## Verified `llama-bench` Measurements (16 Model × GPU Runs)

Reproducible `llama-bench -fa 1 -ngl 99 -r 3 -o json` runs across `pp512` and `tg128` at `d=0`, `4K`, and `16K` context depths. Full provenance & raw JSON at [m904.com/benchmarks/](https://m904.com/benchmarks/).

| GPU Config | Model GGUF | pp512 (tok/s) | tg128 @ 0 ctx | tg128 @ 4K ctx | tg128 @ 16K ctx | BW Eff. | Commit |
| --- | --- | --- | --- | --- | --- | --- | --- |
| NVIDIA H100 80GB HBM3 (79 GB) | `Llama-3.3-70B-Instruct-Q4_K_M.gguf` | 1125.6 | **41.9** | 40.0 | 37.6 | 53.2% | `e1d0e16f7` |
| NVIDIA RTX PRO 6000 Blackwell Workstation Edition (95 GB) | `Llama-3.3-70B-Instruct-Q4_K_M.gguf` | 1062.5 | **24.9** | 23.1 | 22.7 | 59.1% | `e1d0e16f7` |
| 2× NVIDIA GeForce RTX 4090 (47 GB) | `Llama-3.3-70B-Instruct-Q4_K_M.gguf` | 1510.1 | **21.5** | 20.5 | 19.0 | 90.8% | `e1d0e16f7` |
| NVIDIA RTX 6000 Ada Generation (47 GB) | `Llama-3.3-70B-Instruct-Q4_K_M.gguf` | 951.9 | **20.0** | 19.1 | 17.7 | 88.6% | `e1d0e16f7` |
| NVIDIA H100 80GB HBM3 (79 GB) | `Qwen_Qwen3-32B-Q4_K_M.gguf` | 2260.5 | **76.0** | 71.0 | 64.9 | 44.8% | `e1d0e16f7` |
| NVIDIA GeForce RTX 5090 (31 GB) | `Qwen_Qwen3-32B-Q4_K_M.gguf` | 2666.8 | **71.1** | 65.1 | 60.2 | 78.4% | `e1d0e16f7` |
| NVIDIA RTX PRO 6000 Blackwell Workstation Edition (95 GB) | `Qwen_Qwen3-32B-Q4_K_M.gguf` | 2433.2 | **53.3** | 47.2 | 46.3 | 58.8% | `e1d0e16f7` |
| 2× NVIDIA GeForce RTX 4090 (47 GB) | `Qwen_Qwen3-32B-Q4_K_M.gguf` | 2991.5 | **44.8** | 41.5 | 36.8 | 87.9% | `e1d0e16f7` |
| NVIDIA RTX 6000 Ada Generation (47 GB) | `Qwen_Qwen3-32B-Q4_K_M.gguf` | 2122.9 | **41.8** | 38.8 | 34.4 | 86.0% | `e1d0e16f7` |
| NVIDIA A100-SXM4-40GB (40 GB) | `Qwen_Qwen3-32B-Q4_K_M.gguf` | 1257.6 | **40.4** | 38.7 | 35.3 | 51.4% | `e1d0e16f7` |
| NVIDIA GeForce RTX 5090 (31 GB) | `Qwen2.5-7B-Instruct-Q4_K_M.gguf` | 16300.4 | **292.6** | 271.1 | 242.8 | 76.4% | `e1d0e16f7` |
| NVIDIA H100 80GB HBM3 (79 GB) | `Qwen2.5-7B-Instruct-Q4_K_M.gguf` | 10611.8 | **282.0** | 261.6 | 233.9 | 39.4% | `e1d0e16f7` |
| NVIDIA RTX PRO 6000 Blackwell Workstation Edition (95 GB) | `Qwen2.5-7B-Instruct-Q4_K_M.gguf` | 13033.3 | **226.3** | 207.7 | 193.9 | 59.1% | `e1d0e16f7` |
| 2× NVIDIA GeForce RTX 4090 (47 GB) | `Qwen2.5-7B-Instruct-Q4_K_M.gguf` | 12054.5 | **184.6** | 171.0 | 151.3 | 85.7% | `e1d0e16f7` |
| NVIDIA RTX 6000 Ada Generation (47 GB) | `Qwen2.5-7B-Instruct-Q4_K_M.gguf` | 10237.1 | **173.1** | 163.0 | 142.5 | 84.4% | `e1d0e16f7` |
| NVIDIA A100-SXM4-40GB (40 GB) | `Qwen2.5-7B-Instruct-Q4_K_M.gguf` | 5732.4 | **156.3** | 151.3 | 137.0 | 47.0% | `e1d0e16f7` |

## Files in This Repository
- `data/hardware.json` — full structured JSON dataset (identical to [`https://m904.com/data/catalog.json`](https://m904.com/data/catalog.json))
- `data/hardware.csv` — flat CSV ready for Pandas, DuckDB, or spreadsheets
- `data/benchmarks.json` & `data/benchmarks.csv` — verified `llama-bench` runs with CUDA, driver, and commit provenance
- `scripts/run_llama_bench.sh` — reproducible benchmark runner script (`-fa 1 -ngl 99 -r 3 -o json`)

## Contributing & Corrections
Spotted an updated MSRP, real-world `llama.cpp` / MLX tok/s benchmark, or missing local AI rig? Open an issue or PR with a primary source link.
