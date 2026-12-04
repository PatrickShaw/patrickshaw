{ config, lib, pkgs, ... }:
let
  dotfiles = ../../../../macos;
  dockerSettings = "${pkgs.python3}/bin/python3 ${dotfiles}/docker-settings.py --preferences ${dotfiles}/docker-settings.json";
in {
  config = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
    # AppleSymbolicHotKeys in preferences.json is imported whole, so any ID not
    # listed falls back to the macOS default. IDs are opaque; the ones listed:
    #   7-13, 57   keyboard focus (menu bar, Dock, toolbar, status menus...)
    #   15-26      accessibility zoom, invert colours, contrast
    #   30, 31     save / copy selected area (moved to Cmd+Opt+4 / Cmd+Shift+4)
    #   51, 52     window drawer focus, toggle Dock hiding
    #   59, 162    VoiceOver, accessibility controls
    #   60, 61     previous / next input source
    #   65         Finder search window
    #   79-82      move a Space left / right
    #   98         Help menu search
    #   160, 163   Launchpad, Notification Centre
    #   164, 190   Do Not Disturb, Quick Note
    #   176        globe/fn + Space (left as macOS set it)
    #   222        Stage Manager
    targets.darwin.defaults = builtins.fromJSON (builtins.readFile (dotfiles + "/preferences.json"));

    # Without this, changed symbolic hotkeys only apply after logging out.
    home.activation.reloadSymbolicHotKeys = lib.hm.dag.entryAfter [ "setDarwinDefaults" ] ''
      run /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
    '';

    xdg.configFile."macos-setup".source = config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/personal/dotfiles/macos";

    home.file."Library/Services/Copy Path.workflow".source = config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/personal/dotfiles/macos/Copy Path.workflow";

    # Check before the write boundary rather than failing halfway through activation.
    home.activation.checkDockerSettings = lib.hm.dag.entryBefore [ "writeBoundary" ] ''
      ${dockerSettings} --check
    '';
    home.activation.applyDockerSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      run ${dockerSettings}
    '';
  };
}
