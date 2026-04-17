# 🐛 Troubleshooting Guide

Real-world issues encountered during deployment on TI-ONE, with root causes and solutions.

> These are **actual errors** from a V100 instance running TI-ONE's `tilearn-llm` image (Python 3.12, CUDA 12.8). Not hypothetical — I hit every single one.

---

## Table of Contents

- [Python Version Mismatch](#python-version-mismatch)
- [numpy Installation Failure](#numpy-installation-failure)
- [setuptools Error](#setuptools-error)
- [torch Version Conflict](#torch-version-conflict)
- [Docker Limitations](#docker-limitations)
- [flash_attn Import Error](#flash_attn-import-error)
- [Custom Rasterizer Build Failure](#custom-rasterizer-build-failure)
- [Module Not Found Errors](#module-not-found-errors)

---

## Python Version Mismatch

**Symptom:**
```
ERROR: Could not build wheels for numpy, which is required to install pyproject.toml-based projects
```

**Root Cause:**
Hunyuan 3D's `requirements.txt` specifies `numpy==1.24.4`, which does **not** support Python 3.12. TI-ONE's default image ships Python 3.12.

**Solution — Use standalone Python 3.10:**
```bash
curl -L https://github.com/indygreg/python-build-standalone/releases/download/20241016/cpython-3.10.15+20241016-x86_64-unknown-linux-gnu-install_only_stripped.tar.gz -o /tmp/python310.tar.gz
tar xzf /tmp/python310.tar.gz -C /home/tione/notebook/
/home/tione/notebook/python/bin/python3.10 -m venv /home/tione/notebook/py310env
source /home/tione/notebook/py310env/bin/activate
```

**Why not just change the numpy version?**
You can (`numpy>=1.26.0`), but other dependencies also assume Python 3.10. A standalone Python 3.10 avoids cascading issues.

---

## numpy Installation Failure

**Symptom:**
```
AttributeError: module 'pkgutil' has no attribute 'ImpImporter'. Did you mean: 'zipimporter'?
```

**Root Cause:**
Python 3.12 removed `pkgutil.ImpImporter`, which old versions of `setuptools` still reference.

**Solution:**
```bash
pip install "setuptools>=70.0" --force-reinstall
```

---

## setuptools Error

**Symptom:**
```
error: subprocess-exited-with-error
× Getting requirements to build wheel did not run successfully.
```

**Root Cause:**
pip's build isolation creates a fresh environment that doesn't inherit the updated setuptools.

**Solution:**
```bash
pip install <package> --no-build-isolation
```

Or use the standalone Python 3.10 approach (recommended).

---

## torch Version Conflict

**Symptom:**
```
RuntimeError: Detected that PyTorch and torchvision were compiled with different CUDA versions.
```

**Root Cause:**
Installing `open3d` or `pytorch-lightning` via pip pulls in the **latest** torch (e.g., 2.11.0), overwriting the manually installed `torch==2.5.1`.

**Solution:**
```bash
# After installing all other packages, ALWAYS reinstall the correct torch version last:
pip install torch==2.5.1 torchvision==0.20.1 --index-url https://download.pytorch.org/whl/cu121 --force-reinstall
```

**Prevention:**
Pin torch in your install order — install torch first, then install other packages with `--no-deps` when possible.

---

## Docker Limitations

<a id="docker-limitations"></a>

### Docker Build Fails (No Network)

**Symptom:**
```
E: Failed to fetch http://archive.ubuntu.com/ubuntu/...
```

**Root Cause:**
TI-ONE Notebook's Docker daemon does **not** have outbound internet access. `apt-get` and `pip` inside Docker cannot download packages.

**Solution:**
Don't use `docker build` on TI-ONE. Instead:

1. Build the image on a machine with internet (local machine, CVM, or CI/CD)
2. Push to Tencent Cloud TCR (Container Registry)
3. Pull the pre-built image on TI-ONE

### Docker GPU Passthrough Fails

**Symptom:**
```
docker: Error response from daemon: could not select device driver "" with capabilities: [[gpu]].
```

**Root Cause:**
TI-ONE Notebooks don't support `--gpus all` flag. The NVIDIA Container Toolkit is not configured for Docker-in-Docker.

**Solution:**
Use the host GPU directly (no Docker). Or deploy via **TI-ONE Model Service** which handles Docker + GPU natively.

### Correct Docker Workflow for TI-ONE

```
Your Machine / CVM              TCR                    TI-ONE
┌──────────────┐         ┌──────────────┐        ┌──────────────┐
│ docker build │──push──▶│ Image Store  │──pull──▶│ Model Service│
│ docker push  │         │              │        │ (GPU + API)  │
└──────────────┘         └──────────────┘        └──────────────┘
```

---

## flash_attn Import Error

**Symptom:**
```
ImportError: cannot import name 'flash_attn_func' from 'flash_attn'
```

or paths showing `/usr/lib/python3.12/dist-packages/flash_attn/...`

**Root Cause:**
System-installed Python 3.12 packages leak into the Python 3.10 venv's `sys.path`.

**Solution:**
Always use the **absolute path** to the venv Python:
```bash
/home/tione/notebook/py310env/bin/python your_script.py
```

Do NOT rely on `source activate` alone — some system paths may still leak through.

---

## Custom Rasterizer Build Failure

**Symptom:**
```
error: command '/usr/local/cuda/bin/nvcc' failed with exit code 1
fatal error: torch/extension.h: No such file or directory
```

**Root Cause:**
pip's build isolation can't find `torch` headers.

**Solution:**
```bash
cd hy3dpaint/custom_rasterizer
pip install -e . --no-build-isolation
cd ../..
```

The `--no-build-isolation` flag tells pip to use the already-installed torch instead of creating a clean build environment.

**Note:** The custom rasterizer is only needed for **texture painting**. Shape generation works fine without it.

---

## Module Not Found Errors

If you see `ModuleNotFoundError` for various packages, the quickest fix:

```bash
pip install diffusers transformers accelerate safetensors huggingface_hub \
    einops rembg onnxruntime trimesh pymeshlab pyyaml timm \
    omegaconf tqdm scipy scikit-image opencv-python-headless
```

These are all dependencies that `requirements.txt` should have installed but may have failed silently.

---

## 💡 General Tips

1. **Always check Python version first:** `python --version` — if it's 3.12, use standalone Python 3.10.
2. **Use `--no-build-isolation` liberally** on TI-ONE.
3. **Pin torch version** and reinstall it last.
4. **Don't waste time on Docker** inside TI-ONE Notebooks — use host environment directly.
5. **Set auto-stop timer** on your instance to avoid surprise bills.

---

*These issues were encountered on TI-ONE in April 2026. Platform updates may resolve some of them in the future.*
