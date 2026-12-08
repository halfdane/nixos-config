{ lib, stdenvNoCC, fetchurl, makeWrapper, nodejs_22, acpx, git, openssh }:
stdenvNoCC.mkDerivation rec {
  pname = "backpass";
  version = "0.1.46";

  src = fetchurl {
    url = "https://registry.npmjs.org/backpass/-/backpass-${version}.tgz";
    hash = "sha512-iw+LUeJmJHC0n/naGGdDE8MqF/HKrG6HB2bWanV9JqTlcWM19isQvREkfcflHpnQwUxfc5TLELyjt3DOLTE8aw==";
  };
  sourceRoot = "package";

  nativeBuildInputs = [ makeWrapper ];
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib/node_modules/backpass $out/bin
    cp -r . $out/lib/node_modules/backpass
    makeWrapper ${nodejs_22}/bin/node $out/bin/backpass \
      --add-flags $out/lib/node_modules/backpass/bin/backpass.js \
      --prefix PATH : ${lib.makeBinPath [ acpx git openssh ]}
    runHook postInstall
  '';

  meta = {
    description = "Proposes evidence-backed edits to AGENTS.md and skills from past agent sessions";
    homepage = "https://github.com/kunchenguid/backpass";
    license = lib.licenses.mit;
    mainProgram = "backpass";
  };
}
