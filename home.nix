{
  pkgs,
  osConfig,
  lib,
  ...
}:

{
  imports = [
    ./home/graphical.nix
    ./home/workstation.nix
    ./home/npiperelay.nix
  ];

  home.stateVersion = "21.05";
  home.enableNixpkgsReleaseCheck = false;

  home.packages = with pkgs; [
    htop
    imagemagick
    alsa-utils
    ripgrep
    zip
    efibootmgr
    jq
    pciutils
    bat
    screen
    senpai
    gist
    p7zip
    python3
    (callPackage ./neovim { inherit (osConfig.vris) workstation; })
    file
    unzip
    usbutils
    leoPkgs.bin
  ];

  programs.git = {
    enable = true;
    signing.format = "openpgp";
    settings = {
      user.name = "leo60228";
      user.email = "leo@60228.dev";
      init.defaultBranch = "main";
      hub.protocol = "ssh";
      pull.ff = "only";
      rerere.enabled = true;
      merge.conflictStyle = "zdiff3";
      diff.algorithm = "histogram";
      feature.manyFiles = true;
      rebase.autosquash = true;
    };
  };

  programs.jujutsu = {
    enable = true;
    settings = {
      user.name = "leo60228";
      user.email = "leo@60228.dev";
      ui.default-command = "log";
      signing.backend = "gpg";
      signing.behavior = "drop";
      revsets = {
        bookmark-advance-to = "closest_pushable(@)";
        git-sign-on-push = "~signed() & (mine() | committer_email(exact-i:'leo@60228.dev'))";
      };
      revset-aliases."closest_pushable(to)" =
        ''heads(::to & mutable() & ~description(exact:"") & (~empty() | merges()))'';
    };
  };

  programs.home-manager.enable = true;

  systemd.user.startServices = true;

  programs.fastfetch = {
    enable = true;
    settings = {
      modules = [
        "title"
        "separator"
        "os"
        {
          type = "command";
          key = "Host";
          text =
            let
              config = builtins.toJSON {
                modules = [
                  {
                    type = "host";
                    format = "{name}";
                  }
                ];
              };
            in
            "echo '${config}' | fastfetch --pipe -l none --key-type none -c - | sed 's/^Laptop/Framework &/;T;s/7040S/7040 S/'";
        }
        "kernel"
        "uptime"
        "shell"
      ]
      ++ (lib.optionals osConfig.vris.graphical [
        {
          type = "display";
          compactType = "original-with-refresh-rate";
        }
        {
          type = "command";
          key = "DE";
          text = ''
            set -eu -o pipefail
            dbusArgs=(--reply-timeout=50 --print-reply=literal /MainApplication org.freedesktop.DBus.Properties.Get string:org.qtproject.Qt.QCoreApplication string:applicationVersion)
            x="$(dbus-send --dest=org.kde.plasmashell "''${dbusArgs[@]}" | sed 's/^ *variant *//')"
            y="$(dbus-send --dest=org.kde.kded6 "''${dbusArgs[@]}" | sed 's/^ *variant *//')"
            echo "Plasma $x [Frameworks $y] ($XDG_SESSION_TYPE)"
          '';
        }
      ])
      ++ [
        "cpu"
      ]
      ++ (lib.optional osConfig.vris.graphical (
        if osConfig.vris.gpuSupportsStats then
          {
            type = "gpu";
            driverSpecific = true;
            format = "{name} ({core-count}) @ {frequency} ({driver})";
          }
        else
          "gpu"
      ))
      ++ [
        (
          if osConfig.boot.supportedFilesystems.zfs or false then
            {
              type = "command";
              key = "Memory";
              text = ''awk '/^size/{x-=$3}/^c_min/{x+=$3}/^MemTotal/{x+=(y=$2*1024)}/^MemAvailable/{x-=$2*1024}END{z=x*100/y;printf "%.2f GiB / %.2f GiB (\033[3%dm%d%%\033[m)\n", x/1024/1024/1024.0, y/1024/1024/1024.0, (z>80)?1:(z>50?3:2), z}' /proc/spl/kstat/zfs/arcstats /proc/meminfo'';
            }
          else
            "memory"
        )
        "disk"
        {
          type = "battery";
          key = "Battery";
        }
        {
          type = "localip";
          compact = true;
          showPrefixLen = false;
        }
      ];
      logo.color = {
        "1" = "38;2;74;107;175";
        "2" = "38;2;126;177;221";
        "3" = "38;2;74;107;175";
        "4" = "38;2;126;177;221";
        "5" = "38;2;74;107;175";
        "6" = "38;2;126;177;221";
      };
    };
  };

  programs.bash.enable = true;
  programs.bash.initExtra = ''
    PROMPT_COLOR="1;38;2;88;110;117m"
    PS1='\n\[\033[$PROMPT_COLOR\][\[\e]0;\u@\h: \w\a\]$([ -z "$IN_NIX_SHELL" ] && echo "\u@\h" || echo nix-shell):\w]\\$\[\033[0m\] '
    export NIX_SHELL_PRESERVE_PROMPT=1

    [[ $- != *i* ]] && return

    if [ -z "$FASTFETCH_RAN" ]; then
        LD_LIBRARY_PATH="$LD_LIBRARY_PATH:/run/opengl-driver/lib" fastfetch
        export FASTFETCH_RAN=1
    fi
  '';

  home.sessionVariables = {
    EDITOR = "vim";
    RUSTFMT = "rustfmt";
    MANPAGER = "vim '+set laststatus=0' +Man!";
  };

  programs.bash.shellAliases = {
    cat = "bat";
    sudo = "sudo ";
  };

  home.file.".inputrc".text = ''
    $include /etc/inputrc
    "\e[A":history-search-backward
    "\e[B":history-search-forward
    set enable-bracketed-paste on
  '';

  home.file.".XCompose".source = ./files/XCompose;

  xdg.configFile."nixpkgs/config.nix".source = ./files/nixpkgs-config.nix;

  programs.msmtp = {
    enable = true;
  };

  accounts.email.accounts."leo@60228.dev" = {
    primary = true;
    flavor = "gmail.com";
    address = "leo@60228.dev";
    realName = "leo60228";
    userName = "leo@60228.dev";
    msmtp.enable = true;
    msmtp.extraConfig.auth = "oauthbearer";
    passwordCommand = "${pkgs.oama}/bin/oama access leo@60228.dev";
  };

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
    stdlib = ''
      eval _orig_"$(declare -f use_nix)"
      use_nix() {
        _orig_use_nix "$@"
        unset IN_NIX_SHELL
      }

      eval _orig_"$(declare -f use_flake)"
      use_flake() {
        _orig_use_flake "$@"
        unset IN_NIX_SHELL
      }
    '';
  };
}
