# Dockerfile for Hunyuan 3D 2.1
# Use this on CVM/local machine (NOT inside TI-ONE Notebook)
#
# Build:  docker build -t hunyuan3d .
# Run:    docker run --gpus all -p 7860:7860 hunyuan3d

FROM nvidia/cuda:12.1.0-devel-ubuntu22.04

ENV DEBIAN_FRONTEND=noninteractive
ENV PYTHONUNBUFFERED=1

# System dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    python3.10 python3.10-venv python3-pip \
    git wget curl \
    libgl1-mesa-glx libglib2.0-0 \
    && rm -rf /var/lib/apt/lists/*

# Set Python 3.10 as default
RUN update-alternatives --install /usr/bin/python3 python3 /usr/bin/python3.10 1 \
    && update-alternatives --install /usr/bin/python python /usr/bin/python3.10 1

WORKDIR /app

# Install PyTorch first (largest download, cached as separate layer)
RUN pip install --no-cache-dir \
    torch==2.5.1 torchvision==0.20.1 \
    --index-url https://download.pytorch.org/whl/cu121

# Clone Hunyuan 3D
RUN git clone https://github.com/Tencent-Hunyuan/Hunyuan3D-2.1.git /app/Hunyuan3D-2.1

WORKDIR /app/Hunyuan3D-2.1

# Fix numpy version and install dependencies
RUN sed -i 's/numpy==1.24.4/numpy>=1.26.0/' requirements.txt \
    && pip install --no-cache-dir -r requirements.txt \
    && pip install --no-cache-dir trimesh pymeshlab pyyaml timm gradio

# Compile custom rasterizer
RUN cd hy3dpaint/custom_rasterizer \
    && pip install -e . --no-build-isolation \
    && cd ../..

# Compile differentiable renderer
RUN cd hy3dpaint/DifferentiableRenderer \
    && bash compile_mesh_painter.sh \
    && cd ../..

# Download super-resolution model
RUN wget -q https://github.com/xinntao/Real-ESRGAN/releases/download/v0.1.0/RealESRGAN_x4plus.pth \
    -P hy3dpaint/ckpt

# Pre-download model weights (optional, makes first run faster but image larger)
# RUN python -c "from huggingface_hub import snapshot_download; snapshot_download('tencent/Hunyuan3D-2.1')"

EXPOSE 7860

# Default: launch Gradio UI
CMD ["python3", "gradio_app.py", \
     "--model_path", "tencent/Hunyuan3D-2.1", \
     "--subfolder", "hunyuan3d-dit-v2-1", \
     "--low_vram_mode"]
