{ config, ... }: {
  # nix-darwin's services.karabiner-elements predates Karabiner 15's package
  # layout and fails to start the daemons, so use the signed upstream cask.
  # https://github.com/nix-darwin/nix-darwin/issues/1041
  homebrew.casks = [ "karabiner-elements" ];

  home-manager.users.${config.system.primaryUser} = { config, ... }: {
    # Karabiner watches the directory; linking only karabiner.json breaks reloads.
    home.file.".config/karabiner".source = config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/personal/dotfiles/karabiner";
  };
}
