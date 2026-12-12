# Devin CLI (https://cli.devin.ai). Upstream ships statically linked binaries,
# so no patchelf is needed; this just replaces the `curl | bash` installer,
# which would drop a self-updating copy into ~/.local/bin.
#
# To update, bump `version` and `sha256` from:
#   curl -s https://static.devin.ai/cli/current/manifest.json \
#     | jq '.version, .platforms."x86_64-unknown-linux".sha256'
{ lib, stdenvNoCC, fetchurl }:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "devin-cli";
  version = "3000.15.14";

  src = fetchurl {
    url = "https://static.devin.ai/cli/${finalAttrs.version}/devin-${finalAttrs.version}-x86_64-unknown-linux.tar.gz";
    sha256 = "d219f885ed601d1424ae2ecdf5b37441cf60f15a38a4961d2a6f0b41ec913f28";
  };

  sourceRoot = ".";
  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;
  dontPatchELF = true;

  # Keep upstream's bin/ libexec/ share/ layout; the binary locates its
  # telemetry helper relative to itself.
  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -r bin libexec share $out/
    runHook postInstall
  '';

  meta = {
    description = "Devin CLI, Cognition's terminal coding agent";
    homepage = "https://devin.ai";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = "devin";
  };
})
