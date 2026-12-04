{ config, ... }: {
  # Not packaged in nixpkgs.
  homebrew.casks = [ "hammerspoon" ];

  home-manager.users.${config.system.primaryUser} = { config, ... }: {
    home.file.".hammerspoon".source = config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/personal/dotfiles/hammerspoon";
  };
}
