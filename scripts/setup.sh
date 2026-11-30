#!/bin/bash
# Timewalk: SplatKit-World setup on a Vast.ai ComfyUI instance (vastai/comfy template)
set -e
C=/workspace/ComfyUI   # the vastai/comfy template runs ComfyUI from here
echo "ComfyUI at $C"
PY=$(ls /venv/main/bin/python 2>/dev/null || which python3)
cd "$C/custom_nodes"
for r in mickmumpitz/ComfyUI-SplatKit mickmumpitz/ComfyUI-Mickmumpitz-Nodes ostris/ComfyUI-Krea2-Ostris-Edit cubiq/ComfyUI_essentials mickmumpitz/ComfyUI-SplatKit-World; do
  d=$(basename $r); [ -d "$d" ] || git clone -q --depth 1 https://github.com/$r
  [ -f "$d/requirements.txt" ] && $PY -m pip install -q -r "$d/requirements.txt"
done
[ -d ComfyUI_UltimateSDUpscale ] || git clone -q --recursive https://github.com/ssitu/ComfyUI_UltimateSDUpscale
cd "$C"
H=https://huggingface.co
dl(){ curl -sL -C - --create-dirs -o "models/$1" "$H/$2" & }
dl diffusion_models/krea2_turbo_fp8_scaled.safetensors Comfy-Org/Krea-2/resolve/main/diffusion_models/krea2_turbo_fp8_scaled.safetensors
dl text_encoders/qwen3vl_4b_fp8_scaled.safetensors Comfy-Org/Krea-2/resolve/main/text_encoders/qwen3vl_4b_fp8_scaled.safetensors
dl upscale_models/RealESRGAN_x2.pth ai-forever/Real-ESRGAN/resolve/main/RealESRGAN_x2.pth
dl vae/wan_2.1_vae.safetensors Comfy-Org/Wan-2.1/resolve/main/split_files/vae/wan_2.1_vae.safetensors
dl diffusion_models/Wan2_1-I2V-14B-720P_fp8_e4m3fn.safetensors Kijai/WanVideo_comfy/resolve/main/Wan2_1-I2V-14B-720P_fp8_e4m3fn.safetensors
dl loras/pano_video_gen_720p_comfy.safetensors mickmumpitz/Wan2.1-Pano360-LoRA/resolve/main/pano_video_gen_720p_comfy.safetensors
dl loras/lightx2v_T2V_14B_cfg_step_distill_v2_lora_rank64_bf16.safetensors Kijai/WanVideo_comfy/resolve/main/Lightx2v/lightx2v_T2V_14B_cfg_step_distill_v2_lora_rank64_bf16.safetensors
dl text_encoders/umt5_xxl_fp8_e4m3fn_scaled.safetensors Comfy-Org/Wan-2.1/resolve/main/split_files/text_encoders/umt5_xxl_fp8_e4m3fn_scaled.safetensors
dl clip_vision/clip_vision_h.safetensors Comfy-Org/Wan-2.1/resolve/main/split_files/clip_vision/clip_vision_h.safetensors
dl loras/krea2_oedit_360_erp_outpaint_lora_v1.safetensors mickmumpitz/Krea2-360-ERP-LoRAs/resolve/main/krea2_oedit_360_erp_outpaint_lora_v1.safetensors
dl loras/krea2_t2i_360_erp_lora_v1.safetensors mickmumpitz/Krea2-360-ERP-LoRAs/resolve/main/krea2_t2i_360_erp_lora_v1.safetensors
# Spirula Studio (Linux release)
B="$C/custom_nodes/ComfyUI-SplatKit-World/bin"; mkdir -p "$B"
U=https://github.com/harry7557558/spirula-studio/releases/download/v2026.11.12/spirula-2026.11.12-ubuntu-vulkan-x86_64.zip   # pinned release we tested
echo "Spirula: $U"; curl -sL -o /tmp/spirula.zip "$U" && (cd "$B" && unzip -oq /tmp/spirula.zip) && find "$B" -name spirula -type f -exec chmod +x {} \;
wait
# Spirula exits 127 without libOpenGL.so.0 (not in the template image)
apt-get update -qq; apt-get install -y -qq libvulkan1 vulkan-tools libopengl0 libglx0 libegl1 libgl1 libglu1-mesa libxkbcommon0 libx11-6 libxext6 >/dev/null 2>&1 || true
ldd "$B"/*/spirula 2>/dev/null | grep 'not found' || echo "spirula libs OK"
echo "== models"; du -sh models/*/ | sort -h | tail -6
echo "== vulkan"; vulkaninfo --summary 2>&1 | grep -iE "deviceName|apiVersion|error" | head -5
echo "== spirula"; find "$B" -name spirula -type f
# live-link export tools (Hugging Face CLI + node for splat-transform)
/venv/main/bin/pip install -q -U "huggingface_hub[cli]" >/dev/null 2>&1 || pip install -q -U "huggingface_hub[cli]"
ln -sf /venv/main/bin/hf /usr/local/bin/hf 2>/dev/null || true
which node >/dev/null || (curl -fsSL https://deb.nodesource.com/setup_22.x | bash - >/dev/null && apt-get install -y -qq nodejs >/dev/null)
echo "node $(node -v 2>/dev/null)  hf $(which hf)"
echo SETUP_DONE
