{ pkgs, ... }:
{
  programs = {
    dconf.enable = true;
    zsh.enable = true;
    steam = {
      enable = true;
      remotePlay.openFirewall = true;
      dedicatedServer.openFirewall = true;
      gamescopeSession.enable = true; # Optional: enables gamescope compositor
    };

    gnupg.agent = {
      enable = true;
      enableSSHSupport = true;
      # pinentryFlavor = "";
    };

    nix-ld.enable = true;
    nix-ld.libraries = with pkgs; [
      # Playwright browsers
      stdenv.cc.cc.lib
      xorg.libxcb
      xorg.libX11
      xorg.libXrandr
      xorg.libXcomposite
      xorg.libXcursor
      xorg.libXdamage
      xorg.libXi
      xorg.libXext
      xorg.libXfixes
      xorg.libXrender
      gtk3
      pango
      atk
      cairo
      gdk-pixbuf
      glib
      alsa-lib
      freetype
      fontconfig
      dbus
      nspr # libnspr4.so
      nss # libnss3, libnssutil3, libsmime3
      libgbm # libgbm.so.1
      expat # libexpat.so.1
      libxkbcommon # libxkbcommon.so.0
      cups # libcups.so.2 (full chromium only)
    ];
  };

  # Playwright checks libraries with ldd, which does not see nix-ld libraries
  environment.variables.PLAYWRIGHT_SKIP_VALIDATE_HOST_REQUIREMENTS = "1";
}
