{ config, pkgs, inputs, lib, username, ... }:
let
  gitId = import "${inputs.secrets}/identities.nix";
in
{
  imports = [
    inputs.self.homeModules.todo
    inputs.self.homeModules.otto-mate
    inputs.self.homeModules.otto-mate-todos
  ];

  age = {
    identityPaths = [ "/run/agenix/user-ssh-key" ];
    secrets = {
      github-personal.file = "${inputs.secrets}/github-personal.age";
      github-work.file = "${inputs.secrets}/github-work.age";
      hetzner_storage.file = "${inputs.secrets}/hetzner_storage.age";
    };
  };

  programs.ssh = {
    enable = true;

    settings = {
        "github.com" = {
        User = "git";
        IdentityFile = config.age.secrets.github-personal.path;
        IdentitiesOnly = "yes";
      };
      "invent.kde.org" = {
        User = "git";
        IdentityFile = config.age.secrets.github-personal.path;
        IdentitiesOnly = "yes";
      };
      storagebox = {
        HostName = "u564954.your-storagebox.de";
        Port = 23;
        User = "u564954";
        IdentityFile = "/run/user/1000/agenix/hetzner_storage";
        IdentitiesOnly = "yes";
        ForwardAgent = "no";
      };
      # Dedicated alias so the otto-ec work key can be selected by hostname
      "github-otto-ec" = {
        HostName = "github.com";
        User = "git";
        IdentityFile = config.age.secrets.github-work.path;
        IdentitiesOnly = "yes";
      };
    };
  };

  programs.zsh.shellAliases = {
    n = "cd ~/nixos-config";
    oc = "opencode --auto";
    occ = "code . && opencode --auto";
    superbowl = "~/work/minerva/superbowl && task && cd -";
  };


  programs.vscode.enable = true;
  programs.firefox.enable = true;
  programs.chromium.enable = true;

  programs.plasma.enable = true;
  programs.plasma_hacking.enable = true;
  programs.plasma_hacking.aiUsageWidget = true;
  programs.plasma_hacking.komodoWidget = true;
  programs.plasma_hacking.pinnedLaunchers = [
    "applications:systemsettings.desktop"
    "preferred://filemanager"
    "preferred://browser"
  ];
  programs.plasma.input.keyboard.layouts = [{ layout = "us"; variant = "altgr-intl"; }];

  programs.agents.enable = true;
  programs.lazyvim.enable = true;
  programs.fonts.enable = true;
  programs.todo = {
    enable = true;
    directory = "/mnt/synch/phone/todo";
  };
  programs.komodo.enable = true;
  programs.otto_mate.enable = true;
  programs.otto_mate.todos.enable = true;
  programs.backpass.enable = true;
  programs.minerva.enable = true;
  programs.minerva.updateNotifier.enable = true;

  programs.opencode.settings.enabled_providers = lib.mkForce [
    "github-copilot"
    "litellm"
  ];
  programs.opencode.settings.permission.external_directory = lib.mkForce {
    "*" = "ask";
  };
  programs.opencode.cli.keybinds."agent.cycle" = "tab,shift+tab";
  programs.opencode.cli.session.thinking = "show";
  programs.opencode.cli.mini.thinking = "show";
  xdg.configFile."opencode/cli.json".force = true;
  programs.opencode.settings.model = "github-copilot/claude-sonnet-5.5";

  # The locked Minerva path CLI module invokes tar, which looks up gzip via
  # PATH. Keep the activation working until the fixed Minerva revision lands.
  home.activation.pathCliGzip = lib.hm.dag.entryBefore [ "pathCli" ] ''
    export PATH="${pkgs.gzip}/bin:$PATH"
  '';

  home.packages = with pkgs; [
    home-manager
    kdePackages.kdeconnect-kde
    keepassxc
    libsecret
    vlc
    opencode
  ];

  programs.git = {
    enable = true;
    settings = {
      user.name = gitId.personal.name;
      user.email = gitId.personal.email;
      init.defaultBranch = "main";
      push.autoSetupRemote = true;

      url."git@github-otto-ec:otto-ec/".insteadOf = [ "git@github.com:otto-ec/" "https://github.com/otto-ec/" ];
      url."git@github-otto-ec:TomVollerthun1337/".insteadOf = [ "git@github.com:TomVollerthun1337/" "https://github.com/TomVollerthun1337/" ];

      # Absolute store path only (no -i/identity here) so non-interactive
      # contexts (home-manager activation, systemd units, cron - anything
      # without openssh on PATH) can still spawn ssh at all. Identity/key
      # selection is left entirely to ~/.ssh/config's Host-based routing
      # (github.com -> personal, github-otto-ec -> work), which this does
      # not override. This applies everywhere, unlike the gitdir:~/work/**
      # include below - e.g. apm-cli's marketplace cache lives under
      # ~/.apm/cache/, outside ~/work/**, so only an unconditional default
      # like this reaches it.
      core.sshCommand = "${pkgs.openssh}/bin/ssh";
    };
    includes = [{
      condition = "gitdir:~/work/**";
      contents = {
        user.name = gitId.work.name;
        user.email = gitId.work.email;
      };
    }];
  };

  programs.zellij = {
    enable = true;
    settings = {
      default_shell = "${pkgs.zsh}/bin/zsh";
      show_startup_tips = false;
    };
  };

  programs.foot = {
    enable = true;
    settings.main = {
      font = "JetBrainsMono Nerd Font:size=11";
      shell = "${pkgs.zellij}/bin/zellij";
    };
    settings.bell = {
      system = "no";
      notify = "no";
    };
  };

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "x-scheme-handler/http" = "firefox.desktop";
      "x-scheme-handler/https" = "firefox.desktop";
      "text/html" = "firefox.desktop";
    };
  };

  programs.plasma.configFile.kdeglobals.General.BrowserApplication = "firefox.desktop";

  programs.firefox.policies.Preferences."media.use-remote-encoder.video.platform" = {
    Status = "locked";
    Value = true;
  };
}
