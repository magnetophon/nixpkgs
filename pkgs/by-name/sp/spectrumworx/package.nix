{
  stdenv,
  lib,
  fetchFromGitHub,
  gitUpdater,
  cmake,
  pkg-config,
  alsa-lib,
  freetype,
  fontconfig,
  libGL,
  libjack2,
  libx11,
  libxcursor,
  libxext,
  libxinerama,
  libxrandr,
  writableTmpDirAsHomeHook,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "spectrumworx";
  version = "3.0.0";

  src = fetchFromGitHub {
    owner = "surge-synthesizer";
    repo = "SpectrumWorx";
    tag = "v${finalAttrs.version}";
    fetchSubmodules = true;
    hash = "sha256-OB6hHrHnPg8l9Bmj+6O2MOC8O/tP3zLu52pgq/9PB3g=";
  };

  postPatch = ''
    # Upstream derives the fourth CMake version component from the date.
    # Nix's reproducible timestamp can make it negative.
    # substituteInPlace CMakeLists.txt \
    # --replace-fail 'string(TIMESTAMP DAY_OF_YEAR "%j")' '# fixed build version' \
    # --replace-fail 'string(TIMESTAMP YEAR "%Y")' "" \
    # --replace-fail 'math(EXPR PART3 "(''${YEAR}-2025)*366 + ''${DAY_OF_YEAR}")' "" \
    # --replace-fail 'project(SpectrumWorx VERSION 1.1.0.''${PART3} LANGUAGES C CXX)' \
    # 'project(SpectrumWorx VERSION 1.1.0.1 LANGUAGES C CXX)'

    cat > BUILD_VERSION <<EOF
    SST_VERSION_INFO
    41113d0a
    v${finalAttrs.version}
    main
    EOF
  '';

  __structuredAttrs = true;
  strictDeps = true;

  nativeBuildInputs = [
    cmake
    pkg-config
    writableTmpDirAsHomeHook
  ];

  buildInputs = [
    alsa-lib
    freetype
    fontconfig
    libGL
    libjack2
    libx11
    libxcursor
    libxext
    libxinerama
    libxrandr
  ];

  enableParallelBuilding = true;

  # JUCE dlopen's x11 at runtime, crashes without it
  env.NIX_LDFLAGS = "-lX11";

  # Fontconfig error: Cannot load default config file: No such file: (null)
  env.FONTCONFIG_FILE = "${fontconfig.out}/etc/fonts/fonts.conf";

  installPhase = ''
    runHook preInstall

    # Factory data (patches, themes) — provided by upstream's install() rule
    cmake --install .

    mkdir -p $out/lib/{vst3,lv2,clap}

    cp -r SpectrumWorx_artefacts/Release/VST3/SpectrumWorx.vst3 $out/lib/vst3/
    cp -r SpectrumWorx_artefacts/Release/LV2/SpectrumWorx.lv2 $out/lib/lv2/
    cp -r SpectrumWorx_artefacts/Release/CLAP/SpectrumWorx.clap $out/lib/clap/

    install -Dm755 SpectrumWorx_artefacts/Release/Standalone/SpectrumWorx $out/bin/SpectrumWorx

    runHook postInstall
  '';

  passthru.updateScript = gitUpdater { };

  meta = {
    description = "A port of Little Endian's SpectrumWorx effect plugin to modern plugin standards";
    homepage = "https://surge-synth-team.org/SpectrumWorx/";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.linux;
    maintainers = with lib.maintainers; [ magnetophon ];
    mainProgram = "SpectrumWorx";
  };
})
