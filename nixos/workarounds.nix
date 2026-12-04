{ lib, ... }:

# ALL temporary workarounds live in this file. Nothing else.
#
# Cleanup routine: read this file, check each "REMOVE WHEN", delete what is done.
# Each entry fails at eval time when it looks obsolete.
#
# Rules for a new entry:
#   WHAT         - what the workaround changes
#   WHY          - what breaks without it
#   REMOVE WHEN  - the concrete condition
#   ADDED        - date
#   Add a lib.throwIf that fires when the REMOVE WHEN condition looks true.
#
# Overlays apply to home-manager too (home-manager.useGlobalPkgs = true), so
# this also fixes packages that come from home-manager modules.
{
  nixpkgs.overlays = [
    (final: prev: {

      # WHAT         - adds kdePackages.komodo, built from upstream commit a62b1ab3 (pinned, not
      #                touched by nix flake update). To bump: change rev, set hash = lib.fakeHash,
      #                rebuild, paste the reported hash, adjust version.
      # WHY          - nixpkgs does not package KomoDo (KDE todo.txt manager).
      # REMOVE WHEN  - nixpkgs has kdePackages.komodo. Then delete this entry.
      # ADDED        - 2026-11-22
      kdePackages = lib.throwIf (prev.kdePackages ? komodo)
        "workarounds: nixpkgs now has kdePackages.komodo - remove the komodo overlay"
        (prev.kdePackages.overrideScope (kfinal: _: {
          komodo = kfinal.mkKdeDerivation {
            pname = "komodo";
            version = "1.6.0-unstable-2026-12-03";

            src = final.fetchFromGitLab {
              domain = "invent.kde.org";
              owner = "utilities";
              repo = "komodo";
              rev = "a62b1ab3ea748ad5fc4db39204c9a3986e0af2fe";
              hash = "sha256-Law9F0eGjjTkmdDD5CbdPyfD/LEEKtN93+0HgTSyjVc=";
            };

            meta = {
              description = "Todo manager for the todo.txt specification";
              homepage = "https://apps.kde.org/komodo/";
              license = lib.licenses.gpl2Plus;
              mainProgram = "komodo";
            };
          };
        }));
    })
  ];
}
