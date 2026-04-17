#!/usr/bin/env python3
"""
Hunyuan 3D 2.1 — Gradio Web UI Launcher

Launches a browser-based UI where you can upload images and generate 3D models.

Usage:
    python run_gradio.py                    # Default settings
    python run_gradio.py --port 7860        # Custom port
    python run_gradio.py --share            # Create public URL
"""

import argparse
import sys
import os

# Add project paths
HUNYUAN_DIR = "/home/tione/notebook/Hunyuan3D-2.1"

if os.path.exists(HUNYUAN_DIR):
    sys.path.insert(0, os.path.join(HUNYUAN_DIR, "hy3dshape"))
    sys.path.insert(0, os.path.join(HUNYUAN_DIR, "hy3dpaint"))
    os.chdir(HUNYUAN_DIR)
else:
    print(f"❌ Hunyuan3D not found at {HUNYUAN_DIR}")
    sys.exit(1)


def main():
    parser = argparse.ArgumentParser(description="Launch Gradio Web UI")
    parser.add_argument("--port", type=int, default=7860)
    parser.add_argument("--share", action="store_true",
                        help="Create a public Gradio link")
    parser.add_argument("--model-path", type=str, default="tencent/Hunyuan3D-2.1")
    args = parser.parse_args()

    try:
        import gradio as gr
    except ImportError:
        print("Installing Gradio...")
        os.system(f"{sys.executable} -m pip install gradio -q")
        import gradio as gr

    from hy3dshape.pipelines import Hunyuan3DDiTFlowMatchingPipeline
    from PIL import Image
    import time

    print("📦 Loading model...")
    pipeline = Hunyuan3DDiTFlowMatchingPipeline.from_pretrained(args.model_path)
    print("✅ Model loaded!")

    def generate_3d(image, steps, guidance_scale):
        """Generate 3D model from uploaded image."""
        if image is None:
            return None, "❌ Please upload an image."

        t0 = time.time()
        mesh = pipeline(
            image=image,
            num_inference_steps=int(steps),
            guidance_scale=float(guidance_scale),
        )[0]

        output_path = f"/home/tione/notebook/Hunyuan3D-2.1/output_{int(time.time())}.glb"
        mesh.export(output_path)
        elapsed = time.time() - t0

        return output_path, f"✅ Generated in {elapsed:.1f}s — Download the .glb file below."

    # Build Gradio UI
    with gr.Blocks(title="Hunyuan 3D 2.1", theme=gr.themes.Soft()) as demo:
        gr.Markdown("# 🧊 Hunyuan 3D 2.1 — Image to 3D")
        gr.Markdown("Upload an image and generate a 3D model in under 2 minutes.")

        with gr.Row():
            with gr.Column():
                input_image = gr.Image(type="pil", label="📷 Upload Image")
                steps = gr.Slider(10, 50, value=30, step=5, label="Diffusion Steps")
                guidance = gr.Slider(1.0, 10.0, value=5.5, step=0.5, label="Guidance Scale")
                generate_btn = gr.Button("🚀 Generate 3D Model", variant="primary")

            with gr.Column():
                output_file = gr.File(label="📥 Download 3D Model (.glb)")
                status = gr.Textbox(label="Status", interactive=False)

        generate_btn.click(
            fn=generate_3d,
            inputs=[input_image, steps, guidance],
            outputs=[output_file, status],
        )

        gr.Markdown("""
        ---
        💡 **Tips:**
        - More steps = better quality but slower
        - View .glb files at [gltf-viewer.donmccurdy.com](https://gltf-viewer.donmccurdy.com/)
        - Built with ❤️ by Claire He
        """)

    print(f"\n🌐 Launching Gradio on port {args.port}...")
    demo.launch(
        server_name="0.0.0.0",
        server_port=args.port,
        share=args.share,
    )


if __name__ == "__main__":
    main()
