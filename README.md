# 🧊 Hunyuan 3D 2.1 — Deploy on Tencent Cloud TI-ONE

> **From a single image to a production-ready 3D model in under 2 minutes on a V100 GPU.**

This repository documents my hands-on deployment of [Tencent Hunyuan 3D 2.1](https://github.com/Tencent-Hunyuan/Hunyuan3D-2.1) on **Tencent Cloud TI-ONE** platform — including the real-world troubleshooting I went through, automated deployment scripts, and lessons learned.

<p align="center">
  <img src="assets/architecture.svg" alt="Architecture Overview" width="720"/>
</p>

## 📊 Benchmark Results

| Metric | Value |
|--------|-------|
| **GPU** | NVIDIA V100 (32 GB VRAM) |
| **Model Size** | 7.37 GB (shape generation weights) |
| **Diffusion Sampling** | 50 steps, **31 seconds** |
| **Volume Decoding** | 7,134 steps, **53 seconds** |
| **Total Inference** | **~84 seconds** per 3D model |
| **Platform** | TI-ONE Notebook (JupyterLab) |

## 🏗️ Architecture

```
┌──────────────────────────────────────────────────────────────┐
│                     Tencent Cloud VPC                        │
│  ┌────────────────────────────────────────────────────────┐  │
│  │                  TI-ONE Platform                       │  │
│  │  ┌──────────────┐    ┌─────────────────────────────┐   │  │
│  │  │  JupyterLab  │    │     GPU Instance (V100)     │   │  │
│  │  │  Terminal     │───▶│  Python 3.10 (standalone)   │   │  │
│  │  │              │    │  PyTorch 2.5.1 + CUDA 12.1  │   │  │
│  │  └──────────────┘    │  Hunyuan3D-2.1 Pipeline     │   │  │
│  │                      └──────────┬──────────────────┘   │  │
│  │                                 │                      │  │
│  │  ┌──────────────┐    ┌──────────▼──────────────────┐   │  │
│  │  │  CFS Storage │◀───│  Model Weights (7.37 GB)    │   │  │
│  │  │  (Persistent)│    │  from HuggingFace Hub       │   │  │
│  │  └──────────────┘    └─────────────────────────────┘   │  │
│  └────────────────────────────────────────────────────────┘  │
└──────────────────────────────────────────────────────────────┘

Input: 2D Image (.png)  ──▶  DiT Shape Generation (3.3B params)
                         ──▶  Volume Decoding (Marching Cubes)
                         ──▶  Output: 3D Mesh (.glb/.obj)
```

## 🚀 Quick Start

### Option A: One-Click Deploy Script (Recommended)

```bash
git clone https://github.com/heke12345/hunyuan3d-tione-deploy.git
cd hunyuan3d-tione-deploy
bash scripts/setup.sh
```

### Option B: Step-by-Step Manual Deploy

See [docs/STEP_BY_STEP.md](docs/STEP_BY_STEP.md) for the full walkthrough.

### Option C: Docker (For CVM / Local Machine)

```bash
docker build -t hunyuan3d -f Dockerfile .
docker run --gpus all -p 7860:7860 hunyuan3d
```

> ⚠️ Docker does **not** work inside TI-ONE Notebooks (no GPU passthrough, no outbound network in Docker). See [TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md#docker-limitations) for details.

## 📁 Repository Structure

```
hunyuan3d-tione-deploy/
├── README.md                    # You are here
├── Dockerfile                   # Docker deployment (for CVM/local)
├── scripts/
│   ├── setup.sh                 # One-click setup for TI-ONE
│   ├── run_inference.py         # Shape generation script
│   └── run_gradio.py            # Web UI launcher
├── docs/
│   ├── STEP_BY_STEP.md          # Detailed deployment guide
│   ├── TROUBLESHOOTING.md       # Common issues & fixes
│   ├── GPU_SELECTION.md         # GPU comparison & cost analysis
│   └── ARCHITECTURE.md          # System architecture deep-dive
└── assets/
    └── architecture.svg         # Architecture diagram
```

## 🔧 Prerequisites

| Requirement | Specification |
|-------------|--------------|
| **Platform** | Tencent Cloud TI-ONE |
| **GPU** | V100 (32GB) recommended; A10/4090D (24GB) minimum |
| **Image** | `tilearn-llm` series with PyTorch + CUDA |
| **Storage** | ≥ 100GB (model weights ~30GB) |
| **Network** | Internet access required for HuggingFace downloads |

## 🐛 Troubleshooting Highlights

This deployment was **not** smooth — and that's the point. Real-world issues I encountered and solved:

| Issue | Root Cause | Solution |
|-------|-----------|----------|
| `numpy==1.24.4` install fails | Python 3.12 incompatibility | Use standalone Python 3.10 |
| `setuptools` error on pip install | Outdated setuptools in base image | `pip install "setuptools>=70.0" --force-reinstall` |
| `torch` version bumped to 2.11 | `open3d` pulls latest torch | Reinstall `torch==2.5.1` after |
| Docker build fails | No outbound network in TI-ONE Docker | Skip Docker, use host Python |
| `docker run --gpus all` fails | TI-ONE doesn't support GPU passthrough in Docker | Use host GPU directly |
| `flash_attn` import error | System Python 3.12 packages leak into venv | Use absolute path `/py310env/bin/python` |

Full details: [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)

## 💡 Key Takeaways

1. **Python version matters.** Hunyuan 3D requires Python 3.10. TI-ONE's default image ships 3.12 — this single mismatch caused 80% of the issues.

2. **Docker is the right answer — but not everywhere.** TI-ONE Notebooks don't support Docker GPU passthrough. The correct Docker workflow is: build locally → push to TCR → deploy via TI-ONE Model Service.

3. **Standalone Python is a lifesaver.** When you can't control the system Python and can't use Docker, [python-build-standalone](https://github.com/indygreg/python-build-standalone) gives you an isolated Python binary with zero dependencies.

4. **Model weights are the bottleneck.** 7.37 GB download takes longer than actual inference. Pre-caching weights on CFS makes subsequent deployments instant.

## 📈 Cost Analysis

| Scenario | GPU | Time | Cost |
|----------|-----|------|------|
| Quick POC (shape only) | 4090D × 1 | ~1 hour | ¥13 |
| Full deploy + texture | V100 × 1 | ~2 hours | ¥41 |
| Production (Model Service) | A100 × 1 | Always-on | ¥31.5/hr |

## 🎯 Who Is This For

- **Solution Architects** who need to demo Hunyuan 3D to clients
- **AI Engineers** deploying 3D generation models on Tencent Cloud
- **Anyone** who wants a real-world, battle-tested deployment guide (not just copy-paste from README)

## 📚 References

- [Hunyuan 3D 2.1 Official Repo](https://github.com/Tencent-Hunyuan/Hunyuan3D-2.1)
- [TI-ONE Documentation](https://cloud.tencent.com/document/product/851)
- [python-build-standalone](https://github.com/indygreg/python-build-standalone)

## 📝 License

This deployment guide is MIT licensed. Hunyuan 3D 2.1 model is subject to [Tencent's license](https://github.com/Tencent-Hunyuan/Hunyuan3D-2.1/blob/main/LICENSE).

---

<p align="center">
  <em>Built with real sweat on TI-ONE 💪 — Claire He, 2026</em>
</p>
