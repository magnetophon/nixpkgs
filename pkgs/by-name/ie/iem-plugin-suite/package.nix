{
  stdenv,
  lib,
  fetchFromGitHub,
  gitUpdater,
  cmake,
  pkg-config,
  alsa-lib,
  fftwFloat,
  freetype,
  fontconfig,
  makeFontsConf,
  dejavu_fonts,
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
  pname = "iem-plugin-suite";
  version = "1.15.0";

  src = fetchFromGitHub {
    owner = "kronihias";
    repo = "IEMPluginSuite";
    rev = "v${finalAttrs.version}";
    hash = "sha256-JYe09sSG6cbwpBF8LEfsHDC+v9RZCr7VW1sgTYHPEO0=";
    fetchSubmodules = true;
  };

  __structuredAttrs = true;
  strictDeps = true;

  nativeBuildInputs = [
    cmake
    pkg-config
    writableTmpDirAsHomeHook
  ];

  buildInputs = [
    alsa-lib
    fftwFloat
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

  cmakeFlags = [
    # upstream only builds the standalones by default
    (lib.cmakeBool "IEM_BUILD_VST3" true)
    (lib.cmakeBool "IEM_BUILD_LV2" true)
    (lib.cmakeBool "IEM_BUILD_STANDALONE" true)
    # don't copy the plugins to $HOME after building
    (lib.cmakeFeature "IEM_POST_BUILD_INSTALL" "NO")
  ];

  enableParallelBuilding = true;

  env = {
    # JUCE dlopens these at runtime, crashes without them
    NIX_LDFLAGS = toString [
      "-ljack"
      "-lX11"
      "-lXext"
      "-lXcursor"
      "-lXinerama"
      "-lXrandr"
    ];

    NIX_CFLAGS_COMPILE = toString [
      # juce, compiled in this build as part of a Git submodule, uses `-flto` as
      # a Link Time Optimization flag, and instructs the plugin compiled here to
      # use this flag to. This breaks the build for us. Using _fat_ LTO allows
      # successful linking while still providing LTO benefits. If our build of
      # `juce` was used as a dependency, we could have patched that `-flto` line
      # in our juce's source, but that is not possible because it is used as a
      # Git Submodule.
      "-ffat-lto-objects"
    ];

    # The LV2 manifest helper instantiates each plugin's editor at build time.
    # JUCE finds fonts via JUCE_FONT_PATH or /etc/fonts/fonts.conf (not via
    # fontconfig); without any, it gets a null typeface and segfaults.
    JUCE_FONT_PATH = "${dejavu_fonts}/share/fonts/truetype";

    # Fontconfig error: Cannot load default config file: No such file: (null)
    FONTCONFIG_FILE = makeFontsConf { fontDirectories = [ dejavu_fonts ]; };
  };

  # upstream has no install target
  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin $out/lib/vst3 $out/lib/lv2
    install -m755 -t $out/bin */*_artefacts/Release/Standalone/*
    cp -r */*_artefacts/Release/VST3/*.vst3 $out/lib/vst3/
    cp -r */*_artefacts/Release/LV2/*.lv2 $out/lib/lv2/

    runHook postInstall
  '';

  passthru.updateScript = gitUpdater { rev-prefix = "v"; };

  meta = {
    description = "Ambisonic audio plugin suite from IEM";
    homepage = "https://plugins.iem.at/";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.linux;
    maintainers = with lib.maintainers; [ magnetophon ];
  };
})
