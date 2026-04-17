# 💳 GPU Selection Guide

Choosing the right GPU for Hunyuan 3D 2.1 on TI-ONE.

## Quick Recommendation

- **Budget-friendly POC:** 4090D × 1 (¥12.97/hr) — shape generation works perfectly
- **Full pipeline (shape + texture):** V100 × 1 (¥20.31/hr) — enough VRAM for everything
- **Production / batch generation:** A100 × 1 (¥31.50/hr) — fastest, no compromises

## Comparison Table

| GPU | VRAM | Price/hr | Shape Gen | Texture Gen | Notes |
|-----|------|----------|-----------|-------------|-------|
| T4 × 1 | 16 GB | ¥9.55 | ⚠️ Tight | ❌ OOM | Not recommended — too little VRAM |
| A10 × 1 | 24 GB | ¥11.17 | ✅ | ⚠️ low_vram only | Good value, but slow on texture |
| **4090D × 1** | **24 GB** | **¥12.97** | **✅** | **⚠️ low_vram only** | **⭐ Best for POC** |
| V100 × 1 | 32 GB | ¥20.31 | ✅ | ✅ | Comfortable for full pipeline |
| A100 × 1 | 80 GB | ¥31.50 | ✅ | ✅ | Overkill for single inference |

## VRAM Usage Breakdown

| Component | VRAM Required |
|-----------|--------------|
| DiT Shape Model (3.3B params) | ~7 GB |
| Shape Inference Peak | ~16 GB |
| Paint Model (2B params) | ~5 GB |
| Paint Inference Peak | ~22 GB |
| Full Pipeline Peak (without low_vram) | ~28 GB |
| Full Pipeline Peak (with low_vram) | ~18 GB |

## Cost Estimates

| Scenario | GPU | Duration | Cost |
|----------|-----|----------|------|
| Quick test (1-2 models) | 4090D | 1 hr | ¥13 |
| Full deployment + 5 models | V100 | 2 hrs | ¥41 |
| Half-day workshop | V100 | 4 hrs | ¥81 |
| Always-on demo service | A100 | 24 hrs | ¥756 |

> 💡 **Tip:** Enable auto-stop (2 hours) to prevent accidental charges.

## CUDA Compatibility

| GPU | Architecture | CUDA Compute | Recommended PyTorch |
|-----|-------------|-------------|-------------------|
| T4 | Turing | 7.5 | torch 2.x + cu121 |
| A10 | Ampere | 8.6 | torch 2.x + cu121 |
| 4090D | Ada Lovelace | 8.9 | torch 2.x + cu121/cu124 |
| V100 | Volta | 7.0 | torch 2.x + cu121 |
| A100 | Ampere | 8.0 | torch 2.x + cu121/cu124 |

All GPUs work with `--index-url https://download.pytorch.org/whl/cu121`.
