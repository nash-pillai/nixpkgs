{
  lib,
  stdenv,
  fetchurl,
  wrapGAppsHook3,
  autoPatchelfHook,
  alsa-lib,
  curl,
  dbus-glib,
  gtk3,
  libxtst,
  libva,
  pciutils,
  pipewire,
  adwaita-icon-theme,
  patchelfUnstable, # have to use patchelfUnstable to support --no-clobber-old-sections
  writeText,
}:

let
  inherit (lib.importJSON ./sources.json) version sources;

  binaryName = "zen";
  policies = {
    DisableAppUpdate = true;
  };

  policiesJson = writeText "zen-policies.json" (builtins.toJSON { inherit policies; });

in
stdenv.mkDerivation (finalAttrs: {
  pname = "zen-browser-unwrapped";
  inherit version;

  src = fetchurl {
    inherit (sources.${stdenv.hostPlatform.system}) url sha256;
  };

  # The Linux archive unpacks to a single zen/ directory.
  sourceRoot = "zen";

  nativeBuildInputs = [
    wrapGAppsHook3
    autoPatchelfHook
    patchelfUnstable
  ];

  buildInputs = [
    gtk3
    adwaita-icon-theme
    alsa-lib
    dbus-glib
    libxtst
  ];

  runtimeDependencies = [
    curl
    pciutils
    libva.out
  ];

  appendRunpaths = [
    "${pipewire}/lib"
  ];

  # Firefox uses "relrhack" to manually process relocations from a fixed offset
  patchelfFlags = [ "--no-clobber-old-sections" ];

  installPhase = ''
    runHook preInstall

    rm -v updater icons/updater.png updater.ini update-settings.ini

    mkdir -p "$prefix/lib" "$prefix/bin"
    cp -r . "$prefix/lib/zen-browser-${finalAttrs.version}"
    ln -s "$prefix/lib/zen-browser-${finalAttrs.version}/zen" "$out/bin/${binaryName}"

    # See: https://github.com/mozilla/policy-templates/blob/master/README.md
    mkdir -p "$out/lib/zen-browser-${finalAttrs.version}/distribution"
    ln -s ${policiesJson} "$out/lib/zen-browser-${finalAttrs.version}/distribution/policies.json"

    runHook postInstall
  '';

  passthru = {
    inherit binaryName;
    applicationName = "Zen";
    libName = "zen-browser-${finalAttrs.version}";
    withFFmpeg = true;
    withGSSAPI = true;
    gtk3 = gtk3;
    updateScript = ./update.sh;
  };

  meta = {
    changelog = "https://github.com/zen-browser/desktop/releases/tag/${finalAttrs.version}";
    description = "Firefox-based browser with vertical tabs and workspaces";
    homepage = "https://zen-browser.app/";
    license = lib.licenses.mpl20;
    platforms = builtins.attrNames sources;
    hydraPlatforms = [ ];
    maintainers = [ ];
    mainProgram = "zen";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
})
