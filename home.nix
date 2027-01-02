{ config, pkgs, inputs, ... }:

{
  # Home Manager needs a bit of information about you and the
  # paths it should manage.
  home.username = "nettzsu";
  home.homeDirectory = "/home/nettzsu";

  # Packages that should be installed to the user profile.
  home.packages = with pkgs; [
    inputs.herdr-nix.packages.${stdenv.hostPlatform.system}.default
    herdr-core
    btop
    ffmpeg
    ripgrep
    libnotify
    nodejs
    codex
    opencode
    grok-build
    antigravity-cli
    wl-clipboard
    xwayland-satellite
    telegram-desktop
    whatsapp-electron
    libreoffice
    libresprite
    kdePackages.kdenlive
    musescore
    audacity
    ardour
    qpwgraph
    lsp-plugins
    sonic-visualiser
    surge-xt
    geonkick
    openutau
    spotify
    obsidian
    foliate
    papers
    loupe
    gimp
    inkscape
    krita
    graphviz
    anki
    uv
  ];

  # Import the default niri-flake conifg.
  # imports = [ (import "${inputs.niri}/default-config.kdl.nix" inputs) ];
  imports = [
    ./home-manager/git.nix
    ./home-manager/zsh.nix
    ./home-manager/nnn.nix
    ./home-manager/niri.nix
    ./home-manager/neovim.nix
    ./home-manager/fastfetch.nix
    ./home-manager/obs-studio.nix
    ./home-manager/direnv.nix
    ./home-manager/tidalcycles.nix
    inputs.hermes-agent.homeManagerModules.default
    inputs.kverd.homeManagerModules.default
    inputs.zen-browser.homeModules.beta # beta, twilight, or twilight-official
  ];

  # Customize modules here.
  # An example from Home Manager Manual:
  # services.gpg-agent = {
  #   enable = true;
  #   defaultCacheTtl = 1800;
  #   enableSshSupport = true;
  # };
  programs.zen-browser = {
    enable = true;
    setAsDefaultBrowser = true;
  };
  programs.kverd = {
    enable = true;
    languages = [
      {
        code = "pl";
        name = "polski";
        url = "https://kaikki.org/plwiktionary/raw-wiktextract-data.jsonl.gz";
        lemmatizer = "morfeusz";
      }
    ];
  };
  programs.gh.enable = true;
  programs.tmux.enable = true;
  programs.ghostty = {
    enable = true;
    enableZshIntegration = true;
    settings = {
      window-padding-x = 6;
      window-padding-y = 6;
      window-padding-balance = true;
    };
  };
  programs.mpv = {
    enable = true;
    config = {
      osc = false;
    };
  };
  programs.hermes-agent = {
    enable = true;
    desktop.enable = true;
  };

  services.hermes-agent = {
    enable = true;
    gateway.enable = true;
    settings = {
      model.default = "upstage/solar-mini4:free";
      webapp.enabled = true;
      gateway = {
        api_server = {
          enabled = true;
          host = "127.0.0.1";
          port = 8643;
        };
        room_link_url = "http://127.0.0.1:8643";
      };
    };
    environmentFiles = [ "/home/nettzsu/.config/hermes/env" ];
  };

  systemd.user.services.hermes-tunnel = {
    Unit.Description = "Hermes RoomLink tunnel to gestirn";
    Service = {
      ExecStart = "${pkgs.openssh}/bin/ssh -F /dev/null -NT -i %h/.ssh/gestirn"
        + " -o BatchMode=yes -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes"
        + " -o ExitOnForwardFailure=yes -o ConnectTimeout=10"
        + " -o ServerAliveInterval=30 -o ServerAliveCountMax=3"
        + " -L 127.0.0.1:8642:127.0.0.1:8642"
        + " -R 127.0.0.1:8643:127.0.0.1:8643 nettzsu@gestirn";
      Restart = "always";
      RestartSec = 10;
    };
    Install.WantedBy = [ "default.target" ];
  };

  services.syncthing.enable = true;

  stylix.targets = {
    firefox.profileNames = [ "nettzsu" ];
    rofi.enable = false;
  };

  gtk = {
    enable = true;
    iconTheme = {
      package = pkgs.papirus-icon-theme;
      name = "Papirus-Dark";
    };
  };

  xdg.mimeApps = {
    enable = true;
    defaultApplications = let
      images = "org.gnome.Loupe.desktop";
      docs = "org.gnome.Papers.desktop";
    in {
      "image/png" = images;
      "image/jpeg" = images;
      "image/gif" = images;
      "image/webp" = images;
      "image/svg+xml" = images;
      "image/avif" = images;
      "image/heif" = images;
      "image/bmp" = images;
      "image/tiff" = images;
  
      "application/pdf" = docs;
      "image/vnd.djvu" = docs;
      "application/postscript" = docs;
      "application/x-cbz" = docs;
      "application/vnd.comicbook+zip" = docs;
    };
  };

  # This value determines the Home Manager release that your
  # configuration is compatible with. This helps avoid breakage
  # when a new Home Manager release introduces backwards
  # incompatible changes.
  #
  # You can update Home Manager without changing this value. See
  # the Home Manager release notes for a list of state version
  # changes in each release.
  home.stateVersion = "26.05";

  home.enableNixpkgsReleaseCheck = false;

  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;
}

