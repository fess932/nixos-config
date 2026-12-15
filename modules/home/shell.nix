# Оболочка и всё вокруг неё: fish, bash, история, git.
{ pkgs, ... }:

{
  programs.home-manager.enable = true;

  programs.git = {
    enable = true;
    settings.user = {
      name = "fess932";
      email = "fess932@gmail.com";
    };
  };

  # общая история между сессиями/машинами
  programs.atuin = {
    enable = true;
    enableFishIntegration = true;
  };

  # Приветствие в каждой интерактивной fish (вызов — в interactiveShellInit).
  # Оформление под microfetch: его брайлевский логотип, иконки Nerd Font.
  # loadavg вместо cpuusage: cpuusage ждёт 200 мс между замерами /proc/stat.
  # GPU через nvidia-smi: загрузку GPU fastfetch для NVIDIA не умеет.
  programs.fastfetch = {
    enable = true;
    settings = {
      logo = {
        type = "data";
        source = ''
          $1⠀⠀⠀⠀⠀⠀⢼⣿⣄⠀⠀⠀$2⠹⣿⣷⡀⠀⣠⣿⡧⠀⠀⠀⠀⠀⠀
          $1⠀⠀⠀⠀⠀⠀⠈⢿⣿⣆⠀⠀⠀$2⠘⣿⣿⣴⣿⡿⠁⠀⠀⠀⠀⠀⠀
          $1⠀⠀⠀⢠⣿⣿⣿⣿⣿⣿⣿⣿⣿⣷⡜$2⢿⣿⣟⠀⠀⠀$1⢀⡄⠀⠀⠀
          $1⠀⠀⠀⠉⠉⠉⠉$2⣩⣭⡭$1⠉⠉⠉⠉⠉$2⠈⢿⣿⣆⠀$1⢠⣿⣿⠂⠀⠀
          $2⠀⠀⠀⠀⠀⠀⣼⣿⡟⠀⠀⠀⠀⠀⠀⠀⠀⢻⡟$1⣡⣿⣿⠃⠀⠀⠀
          $2⢸⣿⣿⣿⣿⣿⣿⠏⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀$1⣰⣿⣿⣿⣿⣿⣿⡇
          $2⠀⠀⠀⢠⣿⣿⢋$1⣼⣧⠀⠀⠀⠀⠀⠀⠀⠀⣼⣿⡟⠀⠀⠀⠀⠀⠀
          $2⠀⠀⠠⣿⣿⠃⠀$1⠹⣿⣷⡀$2⣀⣀⣀⣀⣀$1⣚⣛⣋$2⣀⣀⣀⣀⠀⠀⠀
          $2⠀⠀⠀⠘⠁⠀⠀⠀$1⣽⣿⣷⡜$2⢿⣿⣿⣿⣿⣿⣿⣿⣿⣿⠃⠀⠀⠀
          $1⠀⠀⠀⠀⠀⠀⢀⣾⣿⠟⣿⣿⡄⠀⠀⠀$2⠹⣿⣷⡀⠀⠀⠀⠀⠀⠀
          $1⠀⠀⠀⠀⠀⠀⢺⣿⠋⠀⠈⢿⣿⣆⠀⠀⠀$2⠙⣿⡗⠀⠀⠀⠀⠀⠀
        '';
        color = { "1" = "blue"; "2" = "cyan"; };
        padding = { top = 1; left = 4; right = 2; };
      };
      display = {
        separator = " ";
        key.width = 16;
        color.keys = "cyan";
        temp.ndigits = 0;
        brightColor = false;
      };
      modules = [
        { type = "title"; format = "{user-name-colored}@{host-name-colored} ~"; }
        { type = "os"; key = "  System"; format = "{pretty-name}"; }
        { type = "kernel"; key = "  Kernel"; format = "{sysname} {release} ({arch})"; }
        { type = "cpu"; key = "  CPU"; temp = true; format = "{name} @ {freq-max} · {temperature}"; }
        { type = "loadavg"; key = "󰓅  Load"; }
        { type = "shell"; key = "  Shell"; format = "{pretty-name}"; }
        { type = "uptime"; key = "󰅐  Uptime"; }
        { type = "memory"; key = "󰍛  Memory"; }
        {
          type = "command";
          key = "󰢮  GPU";
          text = "nvidia-smi --format=csv,noheader,nounits --query-gpu=name,temperature.gpu | awk -F', ' '{printf \"%s · %.0f°C\", $1, $2}'";
        }
        {
          type = "command";
          key = "󰾆  GPU Load";
          # Аналога loadavg у GPU нет: драйвер хранит лишь буфер замеров за
          # последние ~10–20 с. Берём среднее по нему, а не мгновенное значение.
          text = "nvidia-smi -q -d UTILIZATION,POWER | awk '/GPU Utilization Samples/{s=1} s&&/Avg/&&!u{u=$3} /Average Power Draw/&&!p{p=$(NF-1)} /Current Power Limit/&&!l{l=$(NF-1)} END{printf \"%s%% avg · %.0f / %.0f W\", u, p, l}'";
        }
        {
          type = "command";
          key = "󰘚  VRAM";
          text = "nvidia-smi --format=csv,noheader,nounits --query-gpu=memory.used,memory.total | awk -F', ' '{printf \"%.1f GiB / %.1f GiB (%.0f%%)\", $1/1024, $2/1024, 100*$1/$2}'";
        }
        { type = "disk"; key = "󱥎  Storage (/)"; folders = "/"; format = "{size-used} / {size-total} ({size-percentage})"; }
        { type = "colors"; key = "  Colors"; symbol = "circle"; }
      ];
    };
  };

  programs.fish = {
    enable = true;

    shellAliases = {
      startn = "niri-session -l";
      vim = "nvim";
    };

    functions = {
      tl = {
        description = "tsh login на рабочий teleport-прокси";
        wraps = "tsh login";
        body = "tsh login --proxy tp-cloud.wb.ru --auth=passwordless $argv";
      };
    };

    # Выполняется только при логине на первой TTY — автостарт niri.
    # niri-session запускает niri.service в systemd --user: общая сессионная
    # шина с gnome-keyring и порталами, поднимается graphical-session.target,
    # логи в journalctl --user -u niri. Флаг -l обязателен: без него
    # niri-session перезапускает себя через `fish -l`, а тот снова попадает сюда.
    loginShellInit = ''
      if test -z "$WAYLAND_DISPLAY"; and test "$XDG_VTNR" = 1
          niri-session -l
      end
    '';

    interactiveShellInit = ''
      set fish_greeting ""
      if status --is-interactive; and type -q fastfetch
        fastfetch
      end

      function auto_source_uv --on-variable PWD
        if test -d .venv
            source .venv/bin/activate.fish
        else
          if set -q VIRTUAL_ENV
              deactivate
          end
        end
      end

      function fish_prompt
              # Хост (голубой)
              set_color '#5f87d7'
              echo -n (hostname)"@"

              # Пользователь (зелёный)
              set_color '#87d787'
              echo -n (whoami)

              # Текущая директория
              set_color '#afafff'
              echo -n "/"(prompt_pwd)" "

              # Разделитель (фиолетовый)
              set_color '#d7afd7'
              echo -n "❯ "

              # Сброс цвета
              set_color normal
          end
    '';
  };

  programs.bash = {
    enable = true;
    shellAliases = {
      startn = "niri-session -l";
    };
    initExtra = ''
      export PS1="\[\e[38;5;75m\]\u@\h \[\e[38;5;113m\]\w \[\e[38;5;189m\]\$ \[\e[0m\]"
      if [ -z "''${WAYLAND_DISPLAY}" ] && [ "''${XDG_VTNR}" = 1 ]; then
        niri-session -l
      fi
    '';
  };

  home.packages = with pkgs; [
    ripgrep
    xq
  ];
}
