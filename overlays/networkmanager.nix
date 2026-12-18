# Build without the features the device doesn't need: modem, PPP and nmtui
final: prev: {

  networkmanager = prev.networkmanager.overrideAttrs (old: {
    mesonFlags = builtins.filter
      (flag: !builtins.any (opt: final.lib.hasPrefix "-D${opt}=" flag)
        [ "modem_manager" "nmtui" "pppd" ])
      old.mesonFlags
    ++ [ "-Dmodem_manager=false" "-Dnmtui=false" "-Dppp=false" ];

    buildInputs = final.lib.lists.subtractLists [
      final.mobile-broadband-provider-info
      final.modemmanager
      final.newt
      final.ppp
      final.slang
    ]
      old.buildInputs;
  });

}
