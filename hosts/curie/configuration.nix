{ config, pkgs, lib, inputs, username, hostname, ... }:
{
  imports = [
    inputs.aurora.inputs.apple-silicon.nixosModules.default
    inputs.aurora.nixosModules.default
    inputs.aurora.nixosModules.image
    inputs.aurora.nixosModules.installed
    ./machine.nix
    ./work-system.nix
  ];

  nixpkgs.overlays = [
    inputs.aurora.inputs.apple-silicon.overlays.default
    inputs.aurora.overlays.default
    (import ./opencode-wrapper.nix)
    (final: prev: {
      jetbrains = prev.jetbrains // { idea = prev.emptyDirectory; };
    })
    (final: prev: {
      duckdb = prev.emptyDirectory;
    })
  ];

  aurora.update.flake = "/home/${username}/nixos-config#${hostname}";

  boot.loader.timeout = 5;
  boot.loader.grub.timeoutStyle = "menu";

  age.secrets = {
    user-ssh-key = {
      file = "${inputs.secrets}/personal_ssh.age";
      path = "/run/agenix/user-ssh-key";
      owner = "${username}";
      mode = "600";
    };
    "ada_vpn_curie.conf" = {
      file = "${inputs.secrets}/ada_vpn_curie.age";
      path = "/run/agenix/ada_vpn_curie.conf";
      owner = "${username}";
      mode = "600";
    };
    hetzner_synch_webdav.file = "${inputs.secrets}/hetzner_synch_webdav.age";
    github-work = {
      file = "${inputs.secrets}/github-work.age";
      path = "/run/agenix/github-work";
      mode = "600";
    };
  };

  services.maestral = {
    enable = true;
    user = "${username}";
  };
  services.teamviewer.enable = true;
  # Aurora's system Firefox writes /etc/firefox/policies, which shadows the home-manager policies.
  programs.firefox.enable = lib.mkForce false;
  programs.nix-ld.enable = true;
  security.sudo.wheelNeedsPassword = lib.mkForce true;

  networking.hostName = hostname;

  home-manager.backupFileExtension = "hm-bak";

  nix.gc.options = lib.mkForce "--delete-older-than 3d";
  nix.settings = {
    min-free = 5 * 1024 * 1024 * 1024;
    max-free = 15 * 1024 * 1024 * 1024;
  };
  services.journald.settings.Journal.SystemMaxUse = "500M";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "de_DE.UTF-8";
    LC_IDENTIFICATION = "de_DE.UTF-8";
    LC_MEASUREMENT = "de_DE.UTF-8";
    LC_MONETARY = "de_DE.UTF-8";
    LC_NAME = "de_DE.UTF-8";
    LC_NUMERIC = "de_DE.UTF-8";
    LC_PAPER = "de_DE.UTF-8";
    LC_TELEPHONE = "de_DE.UTF-8";
    LC_TIME = "de_DE.UTF-8";
  };

  security.rtkit.enable = true;

  users.users.${username} = {
    isNormalUser = true;
    extraGroups = [ "networkmanager" "wheel" "docker" "input" ];
    shell = pkgs.zsh;
    openssh.authorizedKeys.keys = [ config.my.sshPubKeys.personal ];
  };

  virtualisation.docker.enable = true;
  # Aurora's system SSH server is enabled by default
  services.openssh.enable = lib.mkForce false;

  environment.sessionVariables.NIXOS_OZONE_WL = "1";
  environment.systemPackages = with pkgs; [
    grub2_efi
    gst_all_1.gst-plugins-good
    gst_all_1.gst-plugins-bad
    gst_all_1.gst-plugins-ugly
    gst_all_1.gst-libav
    gst_all_1.gstreamer
    file
    ffmpeg
    openssl
  ];
  programs.git = {
    enable = true;
    config = {
      init.defaultBranch = "main";
    };
  };

  networking.firewall = {
    allowedTCPPortRanges = [ { from = 1714; to = 1764; } ];
    allowedUDPPortRanges = [ { from = 1714; to = 1764; } ];
  };

  services.udev.extraRules = ''
    KERNEL=="uinput", MODE="0660", GROUP="input", SYMLINK+="uinput"
  '';

  services.storagebox = {
    webdav = {
      enable = true;
      username = "u564954-sub1";
      passwordFile = config.age.secrets.hetzner_synch_webdav.path;
    };
  };
}
