retroarch-src: final: prev:
{
  retroarch = prev.retroarch.withCores (cores: [
    prev.libretro.fbneo
    prev.libretro.genesis-plus-gx
    prev.libretro.mgba
    prev.libretro.nestopia
    prev.libretro.puae
    prev.libretro.snes9x
  ]);

  retroarch-bare = (prev.retroarch-bare.override {
    withWayland = false;
    # Only keep the assets the RGUI menu can use
    retroarch-assets = prev.retroarch-assets.overrideAttrs (old: {
      postInstall = ''
        find $out/share/retroarch/assets -mindepth 1 -maxdepth 1 \
          -not -name fonts -not -name pkg -not -name rgui -not -name sounds \
          -exec rm -rf {} +
      '';
    });
  }).overrideAttrs
    (old: {
      # The disable switch doesn't seem to be enough to get rid of these deps
      buildInputs = final.lib.lists.subtractLists [
        # also qt
        final.ffmpeg_7
        # for pipewire
        final.pipewire
        # for qt
        final.qt6.qtbase
      ]
        old.buildInputs;
      nativeBuildInputs = final.lib.lists.subtractLists [
        final.qt6.wrapQtAppsHook
        # pulls gtk in the wrapper
        final.wrapGAppsHook3
      ]
        old.nativeBuildInputs;

      configureFlags = (old.configureFlags or [ ]) ++ [
        "--disable-pipewire"
        "--disable-pulse"
        "--disable-qt"
        "--disable-wayland"
        "--disable-x11"
        "--disable-xinerama"
        "--disable-xrandr"
        "--enable-wifi"
      ];

      src = retroarch-src;
    });
}
