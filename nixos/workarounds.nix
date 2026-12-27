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
              rev = "3d7f2fa4b167e3003a7a2867157d61e1214fef20";
              hash = "sha256-YMegQaeMoTkZIZBfpHA0+iMEPfhyQ3/+oIfp9fMwW7U=";
            };

            meta = {
              description = "Todo manager for the todo.txt specification";
              homepage = "https://apps.kde.org/komodo/";
              license = lib.licenses.gpl2Plus;
              mainProgram = "komodo";
            };
          };
        }));

      # WHAT         - disables the python metadata check for discogs-client.
      # WHY          - build fails in pythonMetadataCheckPhase ("No package metadata was found for
      #                discogs-client"); the dist name is python3-discogs-client. Breaks beets.
      # REMOVE WHEN  - nixpkgs discogs-client is no longer version 2.10 (throws then).
      # ADDED        - 2026-12-27
      pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
        (pyfinal: pyprev: {
          discogs-client = lib.throwIf (pyprev.discogs-client.version != "2.10")
            "workarounds: discogs-client version changed - check if the metadata check passes and remove the override"
            (pyprev.discogs-client.overridePythonAttrs { dontCheckPythonMetadata = true; });
        })
      ];
    })
  ];
}
