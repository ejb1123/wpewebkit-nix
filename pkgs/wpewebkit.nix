# WPEWebKit — the WPE port of WebKit.
# Closely mirrors nixpkgs' webkitgtk package but builds with -DPORT=WPE
# and swaps GTK dependencies for libwpe / wpebackend-fdo.
{
  lib,
  clangStdenv,
  fetchurl,
  fetchpatch,
  replaceVars,
  perl,
  python3,
  ruby,
  gi-docgen,
  bison,
  gperf,
  cmake,
  ninja,
  pkg-config,
  gettext,
  gobject-introspection,
  gnutls,
  libgcrypt,
  libgpg-error,
  wayland,
  wayland-protocols,
  wayland-scanner,
  libwebp,
  libx11,
  libxkbcommon,
  libavif,
  libepoxy,
  libjxl,
  cairo,
  expat,
  libxml2,
  libsoup_3,
  libxslt,
  harfbuzz,
  icu,
  pcre2,
  libsysprof-capture,
  libpthread-stubs,
  nettle,
  libtasn1,
  p11-kit,
  libidn,
  libGL,
  libGLU,
  libgbm,
  libintl,
  lcms2,
  flite,
  fontconfig,
  freetype,
  libjpeg,
  libpng,
  zlib,
  sqlite,
  gst-plugins-base,
  gst-plugins-bad,
  woff2,
  bubblewrap,
  libseccomp,
  libbacktrace,
  systemdLibs,
  xdg-dbus-proxy,
  glib,
  unifdef,
  addDriverRunpath,
  libwpe,
  libwpe-fdo,
  libdrm,
  at-spi2-core,
  systemdSupport ? lib.meta.availableOn clangStdenv.hostPlatform systemdLibs,
  enableExperimental ? false,
  openssl,
  openxr-loader,
  testers,
}:

clangStdenv.mkDerivation (finalAttrs: {
  pname = "wpewebkit";
  version = "2.50.6";

  outputs = [
    "out"
    "dev"
  ];

  # Can't be linked within a 4GB address space.
  separateDebugInfo = clangStdenv.hostPlatform.isLinux && !clangStdenv.hostPlatform.is32bit;

  src = fetchurl {
    url = "https://wpewebkit.org/releases/wpewebkit-${finalAttrs.version}.tar.xz";
    hash = "sha256-iGT9P2EWNw11Ql+bHvpI6xiMz0LJKunoqvLdUfnyfe8=";
  };

  patches = lib.optionals clangStdenv.hostPlatform.isLinux [
    (replaceVars ./wpewebkit-fix-bubblewrap-paths.patch {
      inherit (builtins) storeDir;
      inherit (addDriverRunpath) driverLink;
    })
  ];

  nativeBuildInputs = [
    bison
    cmake
    gettext
    gobject-introspection
    gperf
    ninja
    perl
    perl.pkgs.FileCopyRecursive
    pkg-config
    python3
    ruby
    gi-docgen
    glib # for gdbus-codegen
    unifdef
  ] ++ lib.optionals clangStdenv.hostPlatform.isLinux [
    wayland-scanner
  ];

  buildInputs = [
    at-spi2-core
    cairo
    expat
    flite
    fontconfig
    freetype
    libavif
    libepoxy
    libjxl
    gnutls
    gst-plugins-bad
    gst-plugins-base
    harfbuzz
    icu
    libGL
    libGLU
    libgbm
    libgcrypt
    libgpg-error
    libidn
    libjpeg
    libpng
    libintl
    lcms2
    libpthread-stubs
    libsysprof-capture
    libtasn1
    libwebp
    libxkbcommon
    libxml2
    libxslt
    libbacktrace
    nettle
    p11-kit
    pcre2
    sqlite
    woff2
    zlib
    # WPE-specific
    libwpe
    libwpe-fdo
    libdrm
  ] ++ lib.optionals clangStdenv.hostPlatform.isLinux [
    libseccomp
    wayland
    wayland-protocols
    libx11
  ] ++ lib.optionals systemdSupport [
    systemdLibs
  ] ++ lib.optionals enableExperimental [
    openssl
    openxr-loader
  ];

  propagatedBuildInputs = [
    libsoup_3
    libwpe
  ];

  cmakeFlags = [
    "-DENABLE_INTROSPECTION=ON"
    "-DPORT=WPE"
    "-DUSE_SOUP2=OFF"
    "-DENABLE_DOCUMENTATION=OFF"
    "-DENABLE_WPE_1_1_API=OFF" # build WPE 2.0 API
    "-DENABLE_WPE_PLATFORM=OFF"
    "-DENABLE_WPE_QT_API=OFF"
    "-DENABLE_MINIBROWSER=OFF"
    "-DENABLE_BUBBLEWRAP_SANDBOX=ON"
  ] ++ lib.optionals clangStdenv.hostPlatform.isLinux [
    "-DBWRAP_EXECUTABLE=${lib.getExe bubblewrap}"
    "-DDBUS_PROXY_EXECUTABLE=${lib.getExe xdg-dbus-proxy}"
  ] ++ lib.optionals (!systemdSupport) [
    "-DENABLE_JOURNALD_LOG=OFF"
  ];

  postPatch = ''
    patchShebangs .
  '';

  requiredSystemFeatures = [ "big-parallel" ];

  passthru.tests.pkg-config = testers.testMetaPkgConfig finalAttrs.finalPackage;

  meta = {
    description = "Web content rendering engine, WPE port";
    homepage = "https://wpewebkit.org/";
    license = lib.licenses.bsd2;
    pkgConfigModules = [
      "wpe-webkit-2.0"
      "wpe-web-process-extension-2.0"
    ];
    platforms = lib.platforms.linux;
  };
})
