#!/usr/bin/env python3
"""
Hunyuan 3D 2.1 — Shape Generation Inference Script

Usage:
    python run_inference.py                          # Use default demo image
    python run_inference.py --image /path/to/img.png # Use custom image
    python run_inference.py --output my_model.glb    # Custom output path
    python run_inference.py --steps 50               # More steps = better quality
"""

import argparse
import sys
import os
import time

# Add project paths
PROJECT_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HUNYUAN_DIR = "/home/tione/notebook/Hunyuan3D-2.1"

if os.path.exists(HUNYUAN_DIR):
    sys.path.insert(0, os.path.join(HUNYUAN_DIR, "hy3dshape"))
    os.chdir(HUNYUAN_DIR)
else:
    print(f"❌ Hunyuan3D not found at {HUNYUAN_DIR}")
    print("   Run 'bash scripts/setup.sh' first.")
    sys.exit(1)


def main():
    parser = argparse.ArgumentParser(description="Generate 3D model from image")
    parser.add_argument("--image", type=str, default="assets/demo.png",
                        help="Input image path (default: assets/demo.png)")
    parser.add_argument("--output", type=str, default="output.glb",
                        help="Output 3D model path (default: output.glb)")
    parser.add_argument("--steps", type=int, default=30,
                        help="Number of diffusion steps (default: 30, max: 50)")
    parser.add_argument("--guidance-scale", type=float, default=5.5,
                        help="Guidance scale (default: 5.5)")
    parser.add_argument("--octree-resolution", type=int, default=256,
                        help="Octree resolution (default: 256)")
    parser.add_argument("--model-path", type=str, default="tencent/Hunyuan3D-2.1",
                        help="HuggingFace model path")
    args = parser.parse_args()

    # Validate input
    if not os.path.exists(args.image):
        print(f"❌ Image not found: {args.image}")
        sys.exit(1)

    print("=" * 60)
    print("🧊 Hunyuan 3D 2.1 — Shape Generation")
    print("=" * 60)
    print(f"  Input:      {args.image}")
    print(f"  Output:     {args.output}")
    print(f"  Steps:      {args.steps}")
    print(f"  Guidance:   {args.guidance_scale}")
    print(f"  Resolution: {args.octree_resolution}")
    print()

    # Load model
    print("📦 Loading model...")
    t0 = time.time()

    from hy3dshape.pipelines import Hunyuan3DDiTFlowMatchingPipeline
    pipeline = Hunyuan3DDiTFlowMatchingPipeline.from_pretrained(args.model_path)

    t_load = time.time() - t0
    print(f"  ✅ Model loaded in {t_load:.1f}s")

    # Generate
    print()
    print("🎨 Generating 3D shape...")
    t1 = time.time()

    mesh = pipeline(
        image=args.image,
        num_inference_steps=args.steps,
        guidance_scale=args.guidance_scale,
        octree_resolution=args.octree_resolution,
    )[0]

    t_gen = time.time() - t1
    print(f"  ✅ Generation completed in {t_gen:.1f}s")

    # Export
    mesh.export(args.output)
    file_size = os.path.getsize(args.output) / (1024 * 1024)
    print()
    print("=" * 60)
    print(f"🎉 Done! 3D model saved to: {args.output}")
    print(f"   File size: {file_size:.1f} MB")
    print(f"   Total time: {t_load + t_gen:.1f}s")
    print("=" * 60)
    print()
    print("💡 View your model:")
    print("   1. Download the .glb file")
    print("   2. Open https://gltf-viewer.donmccurdy.com/")
    print("   3. Drag & drop the file to view in 3D!")


if __name__ == "__main__":
    main()
