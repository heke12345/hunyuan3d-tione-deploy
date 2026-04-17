# 📝 Step-by-Step Deployment Guide

A complete walkthrough for deploying Hunyuan 3D 2.1 on Tencent Cloud TI-ONE.

## Prerequisites

- Tencent Cloud account with TI-ONE access
- VPC + Subnet + CFS file system (required for Notebook instances)

---

## Step 1: Create TI-ONE Notebook Instance

1. Go to [TI-ONE Console](https://console.cloud.tencent.com/tione/v2)
2. Click **"开发机"** (Notebook) in the left sidebar
3. Click **"新建"** (Create)

### Configuration

| Setting | Recommended Value |
|---------|------------------|
| **Name** | `hunyuan3d-deploy` |
| **GPU** | V100 × 1 (32GB, ¥20.31/hr) or 4090D × 1 (24GB, ¥12.97/hr) |
| **Image** | `tilearn-llm0.9-torch2.3-py3.10-cuda12.4-gpu` |
| **Storage** | Cloud Disk, 100GB SSD |
| **Auto-stop** | Enable, 2 hours |
| **Internet** | Enable direct internet access |

4. Click **"确定"** and wait 2-3 minutes for the instance to start.
5. Click **"打开"** to enter JupyterLab.

---

## Step 2: Open Terminal

In JupyterLab:
- Click the **"+"** button (top left)
- Select **"Terminal"**

You should be at: `/home/tione/notebook`

---

## Step 3: Run Setup Script

```bash
# Clone this deployment repo
git clone https://github.com/heke12345/hunyuan3d-tione-deploy.git
cd hunyuan3d-tione-deploy

# Run automated setup (~15-20 minutes)
bash scripts/setup.sh
```

The script will:
1. ✅ Check GPU availability
2. ✅ Install standalone Python 3.10 (bypasses Python 3.12 issues)
3. ✅ Create isolated virtual environment
4. ✅ Install PyTorch 2.5.1 + CUDA
5. ✅ Clone Hunyuan 3D repository
6. ✅ Install all dependencies
7. ✅ Verify installation

---

## Step 4: Generate Your First 3D Model

```bash
# Activate the environment
source /home/tione/notebook/py310env/bin/activate

# Generate using the demo image
cd /home/tione/notebook/Hunyuan3D-2.1
python /home/tione/notebook/hunyuan3d-tione-deploy/scripts/run_inference.py
```

Expected output:
```
🧊 Hunyuan 3D 2.1 — Shape Generation
============================================================
  Input:      assets/demo.png
  Output:     output.glb
📦 Loading model...
  ✅ Model loaded in 45.2s
🎨 Generating 3D shape...
  ✅ Generation completed in 84.3s
🎉 Done! 3D model saved to: output.glb
```

---

## Step 5: Use Your Own Image

```bash
# Option A: Download from URL
wget "https://example.com/your-image.png" -O my_image.png
python scripts/run_inference.py --image my_image.png --output my_model.glb

# Option B: Upload via JupyterLab file browser
# (Use the upload button in the left sidebar)
```

---

## Step 6: Launch Web UI (Optional)

```bash
python /home/tione/notebook/hunyuan3d-tione-deploy/scripts/run_gradio.py
```

Open the URL shown in terminal to access the browser-based UI.

---

## Step 7: Download Results

1. In JupyterLab's left sidebar, navigate to the `.glb` file
2. Right-click → **Download**
3. View at [gltf-viewer.donmccurdy.com](https://gltf-viewer.donmccurdy.com/)

---

## Step 8: Stop the Instance!

⚠️ **Don't forget!**

1. Go back to [TI-ONE Console](https://console.cloud.tencent.com/tione/v2)
2. Find your instance → Click **"停止"** (Stop)
3. If you're done for good → Click **"删除"** (Delete)

---

## Performance Reference

| GPU | Model Load | Inference (30 steps) | Total |
|-----|-----------|---------------------|-------|
| V100 (32GB) | ~45s | ~84s | ~2 min |
| 4090D (24GB) | ~40s | ~70s | ~2 min |
| A10 (24GB) | ~50s | ~95s | ~2.5 min |

*First run includes model weight download (~7.37 GB, 5-15 min depending on network).*
