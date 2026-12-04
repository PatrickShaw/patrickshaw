# The one place to change which terminal and browser I currently prefer.
#
# Keybinds and launchers call the generic `terminal` / `browser` commands
# rather than a specific app, so switching apps is a one-line change here
# instead of a hunt through every WM config. The apps themselves are still
# installed in packages.nix / linux-desktop.nix.
{ lib, pkgs, ... }:
let
  isLinux = pkgs.stdenv.hostPlatform.isLinux;

  terminal = "ghostty";
  browser = "firefox";

  # Baked in at build time rather than reading $TERMINAL/$BROWSER, because
  # compositors and launchers don't always inherit the shell's session vars.
  launcher = name: command: pkgs.writeShellScriptBin name ''exec ${command} "$@"'';
in {
  home.sessionVariables = {
    TERMINAL = terminal;
    BROWSER = browser;
  };

  home.packages = lib.mkIf isLinux [
    (launcher "terminal" terminal)
    (launcher "browser" browser)
  ];

  xdg.desktopEntries = lib.mkIf isLinux {
    terminal = {
      name = "Terminal";
      genericName = "Terminal Emulator";
      exec = "terminal";
      icon = "utilities-terminal";
      categories = [ "System" "TerminalEmulator" ];
    };
    browser = {
      name = "Browser";
      genericName = "Web Browser";
      exec = "browser %U";
      icon = "web-browser";
      categories = [ "Network" "WebBrowser" ];
    };
  };
}
