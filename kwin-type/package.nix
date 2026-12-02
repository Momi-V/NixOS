{
  lib,
  stdenv,
  fetchgit,
  pkg-config,
  dbus,
  libei,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "kwin-type";
  version = "0.2";

  src = fetchgit {
    url = "https://git.zx2c4.com/kwin-type";
    rev = "0bc344b0d4a490d91d3a7e5e0cbe6481a4e88ab4";
    hash = "sha256-LxJlIVJAIZONicxnnnOeNemnaccwuPbgrGKV1Poq7aQ=";
  };

  # Send newline characters as Return key events. Some clients (notably VNC viewers)
  # drop newlines from EIS text input because they have no keysym.
  patches = [ ./newline-return.patch ];

  nativeBuildInputs = [ pkg-config ];
  buildInputs = [
    dbus
    libei
  ];

  # Upstream defaults to -march=native, which breaks reproducibility.
  postPatch = ''
    substituteInPlace Makefile --replace-fail "-march=native" ""
  '';

  makeFlags = [ "PREFIX=${placeholder "out"}" ];

  meta = {
    description = "Autotype text from stdin on KDE's KWin Wayland compositor";
    homepage = "https://git.zx2c4.com/kwin-type/about/";
    license = lib.licenses.gpl2Only;
    mainProgram = "kwin-type";
    platforms = lib.platforms.linux;
  };
})
