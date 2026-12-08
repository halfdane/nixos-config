{ lib, buildNpmPackage, fetchurl, jq, nodejs_22 }:
buildNpmPackage rec {
  pname = "acpx";
  version = "0.23.0";

  src = fetchurl {
    url = "https://registry.npmjs.org/acpx/-/acpx-${version}.tgz";
    hash = "sha512-NlViJc5ocUVgzuPdvmWbN9qyokTfeLbZKDdjNgDT7RsvbpS/wGjKsi2GxKlD8l8MuufZfKy8h/LFwQVbON2VzA==";
  };
  sourceRoot = "package";

  nodejs = nodejs_22;
  postPatch = ''
    ${lib.getExe jq} 'del(.devDependencies, .scripts, ."lint-staged", .packageManager)' package.json > package.json.new
    mv package.json.new package.json
    cp ${./package-lock.json} package-lock.json
  '';

  npmDepsHash = "sha256-4cWHCd8uvOE1Q2cUkkGkj5tex97axmaZ5tDHykVQZu4=";
  dontNpmBuild = true;

  meta = {
    description = "Headless CLI client for the Agent Client Protocol";
    homepage = "https://github.com/openclaw/acpx";
    license = lib.licenses.mit;
    mainProgram = "acpx";
  };
}
