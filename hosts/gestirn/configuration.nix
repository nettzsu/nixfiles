{ config, lib, pkgs, inputs, ... }:

{
  # NixOS system configuration for the Hostinger KVM template.
  # Built into a qcow2 by image.nix via nixpkgs' make-disk-image (no nixos-infect).
  imports = [
    ./hardware-configuration.nix
    inputs.epimelios.nixosModules.default
  ];

  services.epimelios = {
    enable = true;
    user = "nettzsu";
    uid = 1000;
    workdir = "/home/nettzsu/wired";
  };

  # BIOS/SeaBIOS GRUB on the single legacy (MBR) disk. `device` is the VPS disk (scsi0),
  # used when the customer runs nixos-rebuild; image.nix overrides it for the build VM.
  boot.loader.grub = {
    enable = true;
    device = "/dev/sda";
    efiSupport = false;
  };
  boot.loader.timeout = 1;

  # Root is the single labelled partition make-disk-image creates; grow it to the
  # provisioned disk size on first boot (Hostinger plans resize the disk).
  boot.growPartition = true;

  # Serial console for Proxmox serial0 + memory hotplug, mirroring GRUB_CMDLINE_LINUX
  # in the other templates.
  boot.kernelParams = [
    "console=tty0"
    "console=ttyS0,115200"
    "earlyprintk=ttyS0,115200"
    "consoleblank=0"
    "memhp_default_state=online"
  ];

  fileSystems."/" = {
    device = "/dev/disk/by-label/nixos";
    fsType = "ext4";
    autoResize = true;
  };

  networking.hostName = "gestirn";
  # cloud-init owns IP assignment, so DHCP must be off (otherwise it races cloud-init).
  networking.useDHCP = lib.mkForce false;
  networking.firewall = {
    enable = true;
    allowedTCPPorts = [ 22 80 443 ];
  };

  time.timeZone = "Europe/Warsaw";
  i18n.defaultLocale = "en_US.UTF-8";

  users.users.nettzsu = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    homeMode = "710";
    linger = true;
    openssh.authorizedKeys.keys = builtins.filter (key: key != "")
      (lib.splitString "\n" (builtins.readFile ./authorized_keys));
  };
  security.sudo.wheelNeedsPassword = false;

  programs.nh = {
    enable = true;
    flake = "/home/nettzsu/wired/nixfiles";
  };

  programs.neovim = {
    enable = true;
    defaultEditor = true;
    configure.customLuaRC = ''
      -- Options
      vim.opt.number = true
      vim.opt.scrolloff = 8
      vim.opt.shiftwidth = 2
      vim.opt.expandtab = true
      vim.opt.termguicolors = false
    '';
  };

  nixpkgs.config.allowUnfreePredicate = pkg: builtins.elem (lib.getName pkg) [
    "antigravity-cli"
  ];

  services.syncthing.enable = true;

  services.openssh = {
    enable = true;
    settings.PermitRootLogin = lib.mkDefault "yes";
  };

  services.tailscale.enable = true;

  sops = {
    defaultSopsFile = ./secrets.yaml;
    age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
    secrets."hermes-env" = {
      format = "yaml";
    };
  };

  services.hermes-agent = {
    enable = true;
    backend.mode = "none";
    settings = {
      model = {
        default = "grok-4.7";
        provider = "xai-oauth";
        base_url = "https://api.x.ai/v1";
      };
      agent.reasoning_effort = "medium";
      webapp = {
        enabled = true;
        host = "100.84.176.18";
        port = "9119";
      };
      gateway = {
        api_server = {
          enabled = true;
          host = "127.0.0.1";
          port = 8642;
        };
        room_link_url = "http://127.0.0.1:8642";
      };
    };
    environmentFiles = [ config.sops.secrets."hermes-env".path ];
    addToSystemPackages = true;
  };

  services.caddy = {
    enable = true;
    email = "maximiliankuzniatsou@gmail.com";
    virtualHosts."nettzsu.tech".extraConfig = ''
      root * ${inputs.site}/public
      file_server
      encode gzip
    '';
    virtualHosts."www.nettzsu.tech".extraConfig = ''
      redir https://nettzsu.tech{uri} permanent
    '';
  };

  # QEMU guest agent: how Proxmox/hVPS talk to the VM (udev-started qemu-guest-agent.service).
  services.qemuGuest.enable = true;

  # Provisioning via the Proxmox cloud-init drive (ide2), same as every other template.
  # Proxmox exposes config through the NoCloud datasource; pin it (NixOS ships no default).
  services.cloud-init = {
    enable = true;
    network.enable = true;
    settings = {
      datasource_list = [ "NoCloud" "ConfigDrive" ];
      preserve_hostname = true;
      # The keys-to-console module's helper (write-ssh-key-fingerprints) isn't shipped in NixOS's
      # cloud-init package, so it errors and downgrades cloud-init to "degraded done" (exit 2).
      # It only prints host-key fingerprints to the console — disable it for a clean exit 0.
      ssh.emit_keys_to_console = false;
    };
  };

  # hVPS drives provisioning by running bare-name commands (sh, cloud-init, chpasswd, ...)
  # through the guest agent, which resolves them on the *agent's* PATH. NixOS gives services a
  # minimal PATH and keeps `sh` only in /bin, so point the agent at the full system environment
  # (setuid wrappers + system path + /bin for sh). Without this, provisioning fails with e.g.
  # "cloud-init: No such file or directory" or "sh: No such file or directory".
  # cloud-init (provisioning CLI) plus the common tools the Debian/Ubuntu templates ship and
  # that hVPS verification invokes by bare name (e.g. `dig` for a DNS check).
  environment.systemPackages = with pkgs; [
    cloud-init
    dnsutils
    nettools
    curl
    wget
    nnn
    git
    gh
    tailscale
    herdr-core
    ghostty.terminfo
    fastfetch
    htop
    antigravity-cli
  ];

  environment.variables = {
    NNN_COLORS = "#04050603;4231";
    NNN_FCOLORS = "030304020706060101050508";
  };

  systemd.services.qemu-guest-agent.environment.PATH =
    lib.mkForce "/run/wrappers/bin:/run/current-system/sw/bin:/bin";

  systemd.tmpfiles.rules = let
    wiredAcl = lib.concatStringsSep "," [
      "user:hermes:rwX"
      "user:nettzsu:rwX"
      "group::---"
      "mask::rwx"
      "other::---"
      "default:user::rwx"
      "default:user:hermes:rwx"
      "default:user:nettzsu:rwx"
      "default:group::---"
      "default:mask::rwx"
      "default:other::---"
    ];
  in [
    "d /home/nettzsu/wired 0700 nettzsu users -"
    "A+ /home/nettzsu/wired - - - - ${wiredAcl}"
    "A+ /home/nettzsu/wired/vlt - - - - user:syncthing:rwX,default:user:syncthing:rwX,mask::rwx,default:mask::rwx"
    "a+ /home/nettzsu - - - - user:hermes:--x,group::---,mask::--x"
  ];

  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };

  system.stateVersion = "26.05";
}
