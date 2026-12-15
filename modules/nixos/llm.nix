# llama.cpp на CUDA в router-режиме: модели из пресетов грузятся в VRAM по
# первому запросу (поле "model") и выгружаются после 10 минут простоя.
# Одновременно держится одна: на 16 ГБ две 12B не влезают, лишняя вытесняется.
# gemma-4-12b-it-q6_k переводит книги в kobibri (192.168.0.200); kobibri сверяет
# имя в /v1/models с именем секции точно, так что другая сборка под старым
# именем (LM Studio на .42) перевод не перехватит.
{ lib, pkgs, ... }:

let
  gemma = pkgs.fetchurl {
    url = "https://huggingface.co/unsloth/gemma-4-12b-it-GGUF/resolve/main/gemma-4-12b-it-Q6_K.gguf";
    sha256 = "6f394336500bb5409bd68c31aa9d75097b5e6104f6cf30c82a09a7b64df41faf";
  };

  # Секция = модель, имя секции = её id в API. Ключи = флаги llama-server без "--".
  # Новая модель: fetchurl (хеш даёт nix-prefetch-url <url>) и секция ниже.
  presets = pkgs.writeText "llama-models.ini" ''
    version = 1

    [*]
    n-gpu-layers = 99
    flash-attn = on
    jinja = true
    parallel = 1

    [gemma-4-12b-it-q6_k]
    model = ${gemma}
    ctx-size = 16384
    ; без размышлений: для перевода в ~4 раза быстрее при почти том же качестве
    reasoning-budget = 0
  '';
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
      models-preset = presets;
      models-max = 1;
      sleep-idle-seconds = 600;
    };
  };
}
