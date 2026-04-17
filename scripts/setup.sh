#!/bin/bash
# ============================================================
# Hunyuan 3D 2.1 — One-Click Setup for TI-ONE
# ============================================================
# This script handles the full deployment on TI-ONE Notebook:
#   1. Downloads standalone Python 3.10 (bypasses system 3.12)
#   2. Creates isolated virtual environment
#   3. Installs PyTorch + all dependencies
#   4. Clones Hunyuan 3D source code
#   5. Compiles custom CUDA rasterizer
#   6. Downloads super-resolution model
#
# Usage:
#   bash setup.sh
#
# Prerequisites:
#   - TI-ONE Notebook with GPU (V100/A10/4090D recommended)
#   - Internet access enabled
# ============================================================

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

WORK_DIR="/home/tione/notebook"
PYTHON_DIR="${WORK_DIR}/python"
VENV_DIR="${WORK_DIR}/py310env"
PROJECT_DIR="${WORK_DIR}/Hunyuan3D-2.1"

echo -e "${BLUE}============================================================${NC}"
echo -e "${BLUE}  🧊 Hunyuan 3D 2.1 — Automated Setup for TI-ONE${NC}"
echo -e "${BLUE}============================================================${NC}"
echo ""

# ------ Step 1: Check GPU ------
echo -e "${YELLOW}[1/7] Checking GPU...${NC}"
if command -v nvidia-smi &> /dev/null; then
    GPU_NAME=$(nvidia-smi --query-gpu=name --format=csv,noheader | head -1)
    GPU_MEM=$(nvidia-smi --query-gpu=memory.total --format=csv,noheader | head -1)
    echo -e "${GREEN}  ✅ GPU detected: ${GPU_NAME} (${GPU_MEM})${NC}"
else
    echo -e "${RED}  ❌ No GPU detected. This script requires a GPU instance.${NC}"
    exit 1
fi

# ------ Step 2: Install Standalone Python 3.10 ------
echo ""
echo -e "${YELLOW}[2/7] Setting up Python 3.10...${NC}"

if [ -f "${PYTHON_DIR}/bin/python3.10" ]; then
    echo -e "${GREEN}  ✅ Python 3.10 already installed.${NC}"
else
    echo "  Downloading standalone Python 3.10..."
    curl -sL https://github.com/indygreg/python-build-standalone/releases/download/20241016/cpython-3.10.15+20241016-x86_64-unknown-linux-gnu-install_only_stripped.tar.gz -o /tmp/python310.tar.gz
    tar xzf /tmp/python310.tar.gz -C ${WORK_DIR}/
    rm /tmp/python310.tar.gz
    echo -e "${GREEN}  ✅ Python 3.10 installed at ${PYTHON_DIR}${NC}"
fi

PYTHON_VERSION=$(${PYTHON_DIR}/bin/python3.10 --version)
echo -e "  Version: ${PYTHON_VERSION}"

# ------ Step 3: Create Virtual Environment ------
echo ""
echo -e "${YELLOW}[3/7] Creating virtual environment...${NC}"

if [ -d "${VENV_DIR}" ]; then
    echo -e "${GREEN}  ✅ Virtual environment already exists.${NC}"
else
    ${PYTHON_DIR}/bin/python3.10 -m venv ${VENV_DIR}
    echo -e "${GREEN}  ✅ Virtual environment created at ${VENV_DIR}${NC}"
fi

# Activate venv
source ${VENV_DIR}/bin/activate
pip install --upgrade pip -q

# ------ Step 4: Install PyTorch ------
echo ""
echo -e "${YELLOW}[4/7] Installing PyTorch 2.5.1 + CUDA...${NC}"

# Detect CUDA version to choose the right torch wheel
CUDA_VERSION=$(nvidia-smi | grep "CUDA Version" | awk '{print $9}')
echo "  Detected CUDA: ${CUDA_VERSION}"

# Use cu121 for broad compatibility (works with CUDA 12.x drivers)
pip install torch==2.5.1 torchvision==0.20.1 --index-url https://download.pytorch.org/whl/cu121 -q

# Verify
python -c "import torch; print(f'  PyTorch {torch.__version__}, CUDA available: {torch.cuda.is_available()}')"
echo -e "${GREEN}  ✅ PyTorch installed successfully.${NC}"

# ------ Step 5: Clone Hunyuan 3D ------
echo ""
echo -e "${YELLOW}[5/7] Cloning Hunyuan 3D 2.1...${NC}"

if [ -d "${PROJECT_DIR}" ]; then
    echo -e "${GREEN}  ✅ Repository already cloned.${NC}"
else
    cd ${WORK_DIR}
    git clone https://github.com/Tencent-Hunyuan/Hunyuan3D-2.1.git
    echo -e "${GREEN}  ✅ Repository cloned.${NC}"
fi

cd ${PROJECT_DIR}

# ------ Step 6: Install Dependencies ------
echo ""
echo -e "${YELLOW}[6/7] Installing dependencies...${NC}"

# Fix numpy version for Python 3.10 compatibility
sed -i 's/numpy==1.24.4/numpy>=1.26.0/' requirements.txt 2>/dev/null || true

pip install -r requirements.txt -q 2>/dev/null || {
    echo -e "${YELLOW}  ⚠️  Some packages failed, installing core deps individually...${NC}"
    pip install numpy scipy pillow tqdm omegaconf einops -q
    pip install diffusers transformers accelerate safetensors huggingface_hub -q
    pip install trimesh pymeshlab pyyaml timm rembg onnxruntime -q
    pip install scikit-image opencv-python-headless -q
}

# Compile custom rasterizer
echo "  Compiling custom rasterizer..."
cd hy3dpaint/custom_rasterizer && pip install -e . --no-build-isolation -q 2>/dev/null && cd ../.. || {
    echo -e "${YELLOW}  ⚠️  Rasterizer compilation failed (texture painting won't work, shape generation is fine)${NC}"
    cd ${PROJECT_DIR}
}

# Download super-resolution model
echo "  Downloading super-resolution model..."
mkdir -p hy3dpaint/ckpt
wget -q https://github.com/xinntao/Real-ESRGAN/releases/download/v0.1.0/RealESRGAN_x4plus.pth -P hy3dpaint/ckpt 2>/dev/null || {
    echo -e "${YELLOW}  ⚠️  Super-resolution model download failed (optional, won't affect shape generation)${NC}"
}

echo -e "${GREEN}  ✅ Dependencies installed.${NC}"

# ------ Step 7: Verify Installation ------
echo ""
echo -e "${YELLOW}[7/7] Verifying installation...${NC}"

python -c "
import sys
sys.path.insert(0, './hy3dshape')
from hy3dshape.pipelines import Hunyuan3DDiTFlowMatchingPipeline
print('  ✅ Hunyuan 3D pipeline imported successfully!')
print(f'  Python: {sys.version.split()[0]}')
import torch
print(f'  PyTorch: {torch.__version__}')
print(f'  CUDA: {torch.version.cuda}')
print(f'  GPU: {torch.cuda.get_device_name(0)}')
"

echo ""
echo -e "${BLUE}============================================================${NC}"
echo -e "${GREEN}  🎉 Setup complete! Ready to generate 3D models.${NC}"
echo -e "${BLUE}============================================================${NC}"
echo ""
echo -e "  Next steps:"
echo -e "  ${YELLOW}1. Generate your first 3D model:${NC}"
echo -e "     python scripts/run_inference.py"
echo ""
echo -e "  ${YELLOW}2. Launch Web UI:${NC}"
echo -e "     python scripts/run_gradio.py"
echo ""
echo -e "  ${YELLOW}3. Use custom image:${NC}"
echo -e "     python scripts/run_inference.py --image /path/to/your/image.png"
echo ""
