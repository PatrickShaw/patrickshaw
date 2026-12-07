{ config, pkgs, ... }:
let
  # Plain nixpkgs build on purpose, even though since 1.0.0 it links the
  # BUSL-1.1 compression engine (nixpkgs' meta.license still only says
  # Apache-2.0). The free-use grant covers us and it's substituted from
  # cache.nixos.org - an Apache-only override meant compiling it locally on
  # every bump. `--no-default-features` gets you back to the Apache-2.0 edition.
  claudeHook = pkgs.writeShellApplication {
    name = "rtk-claude-hook";
    runtimeInputs = [ pkgs.python3 pkgs.rtk ];
    text = ''
      exec python3 "${config.home.homeDirectory}/personal/dotfiles/rtk/claude-hook.py"
    '';
  };
  configPath = if pkgs.stdenv.hostPlatform.isDarwin
    then "Library/Application Support/rtk/config.toml"
    else "${config.xdg.configHome}/rtk/config.toml";
in {
  home.packages = [ pkgs.rtk claudeHook ];
  home.sessionVariables.RTK_TELEMETRY_DISABLED = "1";
  home.file.${configPath}.source = config.lib.file.mkOutOfStoreSymlink
    "${config.home.homeDirectory}/personal/dotfiles/rtk/config.toml";
}
