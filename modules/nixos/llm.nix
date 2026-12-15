# llama.cpp на CUDA: модель для перевода книг в kobibri (192.168.0.200).
# kobibri ходит на :1234/v1 и сверяет имя модели в /v1/models с alias.
{ lib, pkgs, ... }:

let
  gemma = pkgs.fetchurl {
    url = "https://huggingface.co/unsloth/gemma-4-12b-it-GGUF/resolve/main/gemma-4-12b-it-Q6_K.gguf";
    sha256 = "6f394336500bb5409bd68c31aa9d75097b5e6104f6cf30c82a09a7b64df41faf";
  };
in
{
  services.llama-cpp = {
    enable = true;
    # Только sm_89 (RTX 4080): иначе nvcc собирает под все архитектуры, в разы дольше.
    package = (pkgs.llama-cpp.override { cudaSupport = true; }).overrideAttrs (old: {
      cmakeFlags = old.cmakeFlags ++ [ (lib.cmakeFeature "CMAKE_CUDA_ARCHITECTURES" "89") ];
    });
    settings = {
      host = "0.0.0.0";
      port = 1234;
      model = gemma;
      alias = "gemma-4-12b-it";
      n-gpu-layers = 99;
      ctx-size = 16384;
      parallel = 1;
      flash-attn = "on";
      jinja = true;
      # Без размышлений: для перевода в ~4 раза быстрее при почти том же качестве.
      reasoning-budget = 0;
      # Выгружает модель из VRAM после 10 минут простоя, первый запрос поднимает её снова.
      sleep-idle-seconds = 600;
    };
  };
}
