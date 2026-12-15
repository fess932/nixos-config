# NVIDIA-драйвер, Vulkan/VA-API и CUDA.
#
# CUDA одна на всю систему: pkgs.pkgsCuda — nixpkgs с cudaSupport, его сборки
# лежат готовыми в cache.nixos-cuda.org (см. nix.nix). Оттуда же llama-cpp
# (llm.nix) и torch, так что версия CUDA везде одна и двигается вместе с
# flake.lock.
{ config, pkgs, ... }:

let
  cuda = pkgs.pkgsCuda;

  # Python с torch на этой CUDA. Проекты на uv берут torch отсюда:
  #   uv venv --python python3 --system-site-packages
  # и не ставят свой (override-dependencies в pyproject.toml).
  python = cuda.python3.withPackages (ps: with ps; [
    torch
    torchvision
    torchaudio
    flash-attn # qwen-tts; иначе uv собирает его из исходников через nvcc
    torchcodec # f5-tts; колесо из pip собрано под другой torch и не грузится
  ]);
in
{
  services.xserver.videoDrivers = [ "nvidia" ];

  # Ранний KMS: без этого nvidia-drm поднимается одновременно с автологином
  # на tty1, и fbcon успевает перехватить экран уже после старта niri —
  # compositor рисует, а на мониторе остаётся консоль.
  boot.initrd.kernelModules = [
    "nvidia"
    "nvidia_modeset"
    "nvidia_uvm"
    "nvidia_drm"
  ];

  hardware.nvidia = {
    open = false; # если зависает — попробовать переключить
    modesetting.enable = true; # обязателен для Wayland

    # Экспериментально и ломает suspend. Включать, только если после
    # пробуждения артефакты или падают приложения.
    powerManagement.enable = false;
    powerManagement.finegrained = false;
    nvidiaSettings = true;
  };

  hardware.graphics = {
    enable = true;
    enable32Bit = true; # для 32-битных игр
    extraPackages = with pkgs; [
      nvidia-vaapi-driver
      vulkan-loader
      vulkan-validation-layers # ICD-слой, подхватывается загрузчиком Vulkan
    ];
  };

  environment.systemPackages = with pkgs; [
    cuda.cudaPackages.cudatoolkit
    cuda.cudaPackages.cudnn
    python
    pciutils
    vulkan-tools
    nvtop

    ninja
  ];

  environment.sessionVariables = {
    # Драйвер, а за ним библиотеки nix-ld: колёса из PyPI ждут libstdc++ и
    # zlib там, где их держит обычный Linux.
    LD_LIBRARY_PATH = "/run/opengl-driver/lib:/run/current-system/sw/share/nix-ld/lib";

    # Проекты на uv берут python3 отсюда (с torch на этой CUDA), а не качают
    # свой. .venv делается один раз: uv venv --system-site-packages
    UV_PYTHON = "/run/current-system/sw/bin/python3";
    UV_PYTHON_PREFERENCE = "only-system";
  };

  environment.variables = {
    VK_DRIVER_FILES = "/run/opengl-driver/share/vulkan/icd.d/nvidia_icd.x86_64.json";
    VK_ICD_FILENAMES = "/run/opengl-driver/share/vulkan/icd.d/nvidia_icd.x86_64.json";
    CUDA_HOME = "${cuda.cudaPackages.cudatoolkit}";
    CUDA_PATH = "${cuda.cudaPackages.cudatoolkit}";
    # Компилятор, с которым nixpkgs собирает эту CUDA: nvcc с ним точно дружит.
    CUDAHOSTCXX = "${cuda.cudaPackages.backendStdenv.cc}/bin/c++";
  };

  systemd.tmpfiles.rules = [
    # L+  = "создать/обновить симлинк"
    # /usr/src/linux-source-* — путь, который ждут внешние build-системы модулей ядра
    "L+ /usr/src/linux-source-${config.boot.kernelPackages.kernel.version} - - - - ${config.boot.kernelPackages.kernel.src}"
  ];
}
