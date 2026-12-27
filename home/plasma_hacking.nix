{ config, lib, ... }:
let
  cfg = config.programs.plasma_hacking;
in
{
  options.programs.plasma_hacking = {
    enable = lib.mkEnableOption "Plasma configuration and hotkey overrides for hacking productivity";
    virtualDesktopsCount = lib.mkOption {
      type = lib.types.int;
      default = 1;
      description = "Number of KDE virtual desktops to configure.";
      example = 4;
    };
    pinnedLaunchers = lib.mkOption {
      type = lib.types.nullOr (lib.types.listOf lib.types.str);
      default = null;
      description = "Launchers pinned to the task manager. Null keeps the Plasma defaults.";
      example = [ "preferred://browser" "applications:org.jellyfin.JellyfinDesktop.desktop" ];
    };
    aiUsageWidget = lib.mkEnableOption "the tideSI plasmoid in the panel, left of the system tray";
    komodoWidget = lib.mkEnableOption "the KomoDo plasmoid in the panel, left of the system tray";
    unattended = lib.mkEnableOption "an always-on session: no screen locking, no password on resume, no auto-suspend, lid close ignored";
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = config.programs.plasma.enable;
        message = ''
          programs.plasma_hacking.enable = true requires plasma-manager to be active.
          Set programs.plasma.enable = true on this host.
        '';
      }
      {
        assertion = !cfg.aiUsageWidget || config.programs.minerva.enable;
        message = ''
          programs.plasma_hacking.aiUsageWidget = true requires the tideSI
          package, which is only installed via programs.minerva.enable = true.
        '';
      }
      {
        assertion = !cfg.komodoWidget || config.programs.komodo.enable;
        message = ''
          programs.plasma_hacking.komodoWidget = true requires the KomoDo
          package, which is only installed via programs.komodo.enable = true.
        '';
      }
    ];

    programs.plasma = {
      # remove everything manual and let plasma-manager take care of it
      overrideConfig = true;

      configFile = {
        ksmserverrc.General.confirmLogout = false;
        ksmserverrc.General.loginMode = "emptySession";
        kwalletrc.Wallet."Default Wallet" = "kdewallet";
        kwinrc.Effect-zoom.PointerAxisGestureModifiers = "Meta";
        kscreenlockerrc.Daemon = lib.mkIf cfg.unattended {
          Autolock = false;
          LockOnResume = false;
          LockOnStart = false;
          RequirePassword = false;
          Timeout = 0;
        };
      };

      powerdevil = lib.mkIf cfg.unattended {
        AC = {
          turnOffDisplay.idleTimeout = "never";
          autoSuspend.action = "nothing";
          whenLaptopLidClosed = "doNothing";
        };
      };

      workspace = {
        colorScheme = "BreezeDark";
        theme = "breeze-dark";
      };
      kwin.virtualDesktops.number = 6;
      kwin.virtualDesktops.rows = 2;

      # ---------------------
      # SHORTCUTS
      # ---------------------

      # Meta+Return → Foot terminal with Zellij.
      hotkeys.commands."launch-foot" = {
        name = "Launch Foot";
        key = "Meta+Return";
        command = "foot";
      };


      configFile.kwinrc = {
        # disable screen edges entirely
        "Windows"."ElectricBorders" = 0;
        "Effect-overview"."BorderActivate" = 9;
        # Prevent accidental launcher pop-ups: Meta alone should be a plain modifier,
        # not trigger anything on release.
        "ModifierOnlyShortcuts"."Meta" = "";
        
        "Windows"."PerOutputVirtualDesktops" = true;
        "TabBox"."MultiScreenMode" = 1;
        "TabBoxAlternative"."MultiScreenMode" = 1;
      };

      shortcuts = {
        kwin = {
          # Switch to virtual desktop N
          "Switch to Desktop 1" = "Meta+1";
          "Switch to Desktop 2" = "Meta+2";
          "Switch to Desktop 3" = "Meta+3";
          "Switch to Desktop 4" = "Meta+4";
          "Switch to Desktop 5" = "Meta+5";
          "Switch to Desktop 6" = "Meta+6";

          # Move active window to virtual desktop N
          "Window to Desktop 1" = "Meta+Ctrl+1";
          "Window to Desktop 2" = "Meta+Ctrl+2";
          "Window to Desktop 3" = "Meta+Ctrl+3";
          "Window to Desktop 4" = "Meta+Ctrl+4";
          "Window to Desktop 5" = "Meta+Ctrl+5";
          "Window to Desktop 6" = "Meta+Ctrl+6";

          # Window management (i3-style)
          "Window Close"      = ["Meta+Q" "Meta+Shift+Q"];
          "Window Maximize" = "Meta+F";
          "Show Desktop"      = [];  # clear Meta+D; reassigned to launcher below

          "Activate Window Demanding Attention" = "Meta+U";
        };

        # Meta+D → app launcher (replaces dmenu/rofi muscle memory)
        "plasmashell"."activate application launcher" = "Meta+D";
        # Free up Meta+Q (was "Show Activity Switcher") so it can close windows instead
        "plasmashell"."manage activities" = [];
        # Klipper history on Meta+Shift+V (macOS clipboard-manager style).
        # Meta+V is taken by xremap for paste (nixos/macos_keys.nix).
        "plasmashell"."show-on-mouse-pos" = "Meta+Shift+V";

        # Disable Meta+E silently opening Dolphin
        "org.kde.dolphin.desktop"."_launch" = [];

        "org.kde.spectacle.desktop" = {
          RecordRegion = "Meta+Shift+R";
          RectangularRegionScreenShot = ["Meta+R" "Meta+Shift+Print"];
        };
      };


      # ----------------------
      # TASK BAR
      # ----------------------

      panels = [
        {
          location = "bottom";
          screen = "all";
          height = 40;
          widgets = [
            "org.kde.plasma.kickoff"
            "org.kde.plasma.pager"
            {
              iconTasks = {
                iconsOnly = false;
                appearance.rows.multirowView = "lowSpace";
                behavior.showTasks.onlyInCurrentScreen = true;
              } // lib.optionalAttrs (cfg.pinnedLaunchers != null) {
                launchers = cfg.pinnedLaunchers;
              };
            }
          ]
          ++ lib.optionals cfg.aiUsageWidget [
            { panelSpacer.expanding = true; }
            {
              name = "org.muddyblack.tidesi";
              config.General = {
                claudeEnabled = false;
                antigravityEnabled = false;
                openaiEnabled = false;
                kiroEnabled = false;
                grokEnabled = false;
                copilotEnabled = true;
                sessionsEnabled = false;
              };
            }
          ]
          ++ lib.optionals cfg.komodoWidget [
            {
              name = "org.kde.komodo.widget";
              config.General.filePath = "file://${config.programs.todo.directory}/todo.txt";
              config.General.showTopmostTask = true;
            }
          ]
          ++ [
            "org.kde.plasma.marginsseparator"
            {
              systemTray.items.hidden = [
                "org.kde.plasma.brightness"
                "org.kde.plasma.networkmanagement"
                "TeamViewer"
                "org.kde.plasma.mediacontroller"
                "org.kde.merkuro.contact.applet"
                "org.kde.plasma.notifications"
                "org.kde.plasma.clipboard"
              ];
            }
            "org.kde.plasma.digitalclock"
          ];
        }
      ];

    };
  };
}
