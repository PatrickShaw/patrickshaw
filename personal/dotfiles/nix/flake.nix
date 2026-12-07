{
  inputs = {
    nixpkgs = { url = "github:nixos/nixpkgs/nixos-unstable"; };

    # nixpkgs-wayland.url = "github:nix-community/nixpkgs-wayland";
    # nixpkgs-wayland.inputs.nixpkgs.follows = "nixpkgs";

    # For whatever reason, using Hyprland, even with the cache declared and the binary cache declared and no nixpkgs.follows, everything in Hyprland was being rebuild. It _might_ be because I used Hyprland's overlay but from what i can see, it looks like upstream NixOS seems to be fairly up to date with Hyprland's actual flake so meh, i'm not gonna investigate further
    # hyprland.url = "github:hyprwm/Hyprland";
    # Taking too long to rebuild whatever Hyprland's version of wlroots wants I think
    # hyprland.inputs.nixpkgs.follows = "nixpkgs";
    
    # rust-overlay.url = "github:oxalica/rust-overlay";

    # eww.url = "github:ralismark/eww/tray-3";
    # eww.inputs.nixpkgs.follows = "nixpkgs";
    # eww.inputs.rust-overlay.follows = "rust-overlay";

    # helix.url = "github:helix-editor/helix";
    # helix.inputs.nixpkgs.follows = "nixpkgs";
    # helix.inputs.rust-overlay.follows = "rust-overlay";



    # nix-gaming.url = "github:fufexan/nix-gaming";
    # nix-gaming.inputs.nixpkgs.follows = "nixpkgs";

    # nice-overlays.url = "./linux/nice-overlays";
  };
  nixConfig = {
  };
  outputs = { self, ... }@inputs: 
  {
    nixosModules = {
      graphics = { pkgs, ... }: {
        hardware.graphics = {
          extraPackages = [
            # See https://nixos.wiki/wiki/Accelerated_Video_Playback
            pkgs.libva-vdpau-driver
            pkgs.libvdpau-va-gl
          ];
        };
      };
      darkman-geoclue = { ... }: {
        # Darkman runs as a Home Manager user service, but GeoClue application
        # permissions are enforced by the NixOS system service.
        services.geoclue2.appConfig.darkman = {
          desktopID = "nl.whynothugo.darkman";
          isAllowed = true;
          isSystem = false;
        };
      };
      intel-integrated-graphics = { pkgs, ... }: {
        imports = [self.nixosModules.graphics];
        hardware.graphics = {
          extraPackages = [
            # See https://nixos.wiki/wiki/Accelerated_Video_Playback
            pkgs.intel-media-driver
          ];
      };
        environment.sessionVariables = {
          LIBVA_DRIVER_NAME="iHD";
          # What I currently use as my wlroots backend ATM
          WLR_RENDERER = "vulkan";
        };
      };
      nvidia = { config, pkgs, ... }: {
        imports = [self.nixosModules.graphics];
        services.xserver.videoDrivers = [ "nvidia" ];
        # hardware.nvidia = {
        #   package = config.boot.kernelPackages.nvidiaPackages.stable;
        # };

        environment.sessionVariables = {
          # What I currently use as my wlroots backend ATM
          WLR_RENDERER = "vulkan";
        };

        hardware.graphics = {
          extraPackages = [
            # See: https://nixos.wiki/wiki/Accelerated_Video_Playback
            pkgs.nvidia-vaapi-driver
          ];
        };

        environment.systemPackages =[
          pkgs.lact
        ];

        # See https://github.com/paschoal/dotfiles/blob/master/hardware/radeon/default.nix
        systemd.services.lact = {
          description = "AMDGPU Control Daemon";
          after = ["multi-user.target"];
          wantedBy = ["multi-user.target"];
          serviceConfig = {
            ExecStart = "${pkgs.lact}/bin/lact daemon";
          };
          enable = true;
        };
      };
      binary-cache = import ./shared/binary-caching.nix;
      nvidia-a1000 = { ... }: {
        imports = [self.nixosModules.nvidia];
        hardware.nvidia = {
          # https://nixos.wiki/wiki/Nvidia mentions it'll fix sleep
          powerManagement.enable = true;
          powerManagement.finegrained = false;
          modesetting.enable = false;

          open = false;

          prime = {
            offload = {
              enable = true;
              enableOffloadCmd = true;
            };
          };
        };
        environment.sessionVariables = {
          # WLR_NO_HARDWARE_CURSORS="1";

          # Update: Realisitically, not worth offloading everything
          # https://nixos.wiki/wiki/Nvidia
          # __NV_PRIME_RENDER_OFFLOAD="1";
          # __NV_PRIME_RENDER_OFFLOAD_PROVIDER="NVIDIA-G0";
          # __VK_LAYER_NV_optimus="NVIDIA_only";
        };
      };
      nvidia-gtx1060 = { config, ... }: {
        boot.kernelModules = [
          "nvidia"
          "nvidia_modeset"
          "nvidia_uvm"
          "nvidia_drm"
        ];
        imports = [self.nixosModules.nvidia];
        hardware.nvidia = {
          open = false; 
          # See KMS doco in Arch. Meant to enable newer rendering methods, etc
          modesetting.enable = true;
          # Newer drivers dropped Pascal so production just logs "No NVIDIA GPU
          # found" and Hyprland falls over on simpledrm - you get a black screen.
          # 580 is the legacy branch NVIDIA points the 1060 at
          package = config.boot.kernelPackages.nvidiaPackages.legacy_580;
          # Without this VRAM isn't saved across suspend, so resume comes back
          # to Xid 13s and failed page flips - looks like the machine's dead
          powerManagement.enable = true;
        };
        environment.sessionVariables = {
          # Won't render hardware cursors
          # WLR_NO_HARDWARE_CURSORS="1";
          
          # See: https://wiki.hyprland.org/Configuring/Environment-variables/
          # See: https://github.com/hyprwm/Hyprland/issues/1878
          # GBM_BACKEND="nvidia";
          __GLX_VENDOR_LIBRARY_NAME="nvidia";
          LIBVA_DRIVER_NAME="nvidia";
          

        };
      };
      text-to-speech = { ... }: {
        # services.tts.servers = {
        #   english = {
        #     port = 5300;
        #     model = "tts_models/en/ljspeech/tacotron2-DDC";
        #     enable = true;
        #   };
        # };
      };
      vfio = { ... }: {
        systemd.tmpfiles.rules = [ "f /dev/shm/looking-glass 0660 1000 kvm -" ];
        environment.sessionVariables = {
        LIBVIRT_DEFAULT_URI = [ "qemu:///system" ];
      };
    };
      base = { ... }: {
        imports = [
          ./shared/configuration.nix
        ];
      };
      modern-init = { config, lib, ... }: {
        system.nixos-init.enable = true; 
        services.userborn.enable = true;
        boot.initrd.systemd.enable = true;
        system.etc.overlay.enable = true;


        # nixpkgs only orders rw-etc after /sysroot, so a persisted /.rw-etc so you end up with a race when using my impermanence.nix settings.
        boot.initrd.systemd.services.rw-etc.unitConfig.RequiresMountsFor = [ "/sysroot/.rw-etc" ];

        # userborn's StateDirectory pulls in /var/lib, and systemd only treats
        # a mount as extrinsic if x-initrd.mount shows up in mountinfo - which
        # it doesn't for the initrd's /var/lib bind mount. So var-lib.mount gets
        # Conflicts=umount.target and shutdown hits an ordering cycle via
        # local-fs-pre. systemd drops the job either way, this just stops the
        # cycle (and the noise) by giving it the deps an extrinsic mount gets.
        systemd.units."var-lib.mount" = lib.mkIf (config.fileSystems ? "/var/lib") {
          overrideStrategy = "asDropin";
          text = ''
            [Unit]
            DefaultDependencies=no
          '';
        };
      };
      barebones = { lib, pkgs, ... }:  {
        imports = [
          self.nixosModules.modern-init
          ./shared/interactive-fish.nix
        ];
        environment.variables = {
          EDITOR = "nvim";
        };
        nix.gc = {
          automatic = lib.mkDefault true;
          options = lib.mkDefault "--delete-older-than 30d";
        };
        environment.systemPackages = [
          pkgs.lm_sensors
          pkgs.neovim # TODO: Find a minmal set of nvim packages
          pkgs.git
        ];

        # Be careful: If you do not add these flags to scripts that when running nix commands, these commands will fail for those who don't enable these flags via configurations
        nix.settings.experimental-features = [ "flakes" "nix-command" ];

        i18n.defaultLocale = "en_AU.UTF-8";
        
        hardware.enableRedistributableFirmware = true;
        # Bootloader/EFI
        boot.loader.systemd-boot.enable = lib.mkDefault true;
        boot.loader.efi.canTouchEfiVariables = lib.mkDefault true;
        boot.loader.timeout = lib.mkDefault 2;

        # Time
        services.chrony.enable = true;
        services.chrony.enableNTS = true;
        services.timesyncd.enable = false;
        networking.timeServers = 
        # Defaults don't seem to support NTS
        # options.networking.timeServers.default
          # ++ 
          [ 
            "time.cloudflare.com"
            "nts.netnod.se" # This ones a lot slower but prefer to have it for the sake of redundancy
          ];

        environment.etc = {
          # This is to make systemd past boots of journals actually log out when listed
          # See https://www.reddit.com/r/NixOS/comments/kgziex/journald_not_keeping_past_boot_logs/
          machine-id.text = "152099709ccc4cc79fec46efcb18d2a1";

          # Note: Writing systemd units here won't work. Use systemd.user.*
        };

        
        # For whatever reason, systemd's oom is disabled anyway so we enable our own
        systemd.oomd.enable = false;
        services.earlyoom.enable = true;
        
        nixpkgs.config.allowUnfree = lib.mkDefault true;
      };
      cosmic = { pkgs, ... }: {
        imports = [
          self.nixosModules.pipewire
        ];

        services.displayManager = {
          cosmic-greeter.enable = true;
          autoLogin = {
            enable = true;
            user = "pshaw";
          };
        };
        services.desktopManager.cosmic = {
          enable = true;
        };
        services.system76-scheduler.enable = true;
      };
      gnome = { pkgs, ... }: {
        imports = [
          self.nixosModules.pipewire
        ];
        services.pulseaudio.enable = false;
        services.displayManager.gdm.enable = true;
        services.desktopManager.gnome.enable = true;
        services.displayManager.gdm.wayland = true;

        # Auto rotate
        # See https://wiki.nixos.org/wiki/GNOME
        hardware.sensor.iio.enable = true;

        # Assuming this is on by default
        #xdg.portal = {
        #  enable = true;
        #  wlr.enable = true;
        #   extraPortals = [
              # pkgs.xdg-desktop-portal-gtk
              # Saw this declared in: https://discourse.nixos.org/t/xdg-desktop-portal-not-working-on-wayland-while-kde-is-installed/20919
              #wayland-pkgs.xdg-desktop-portal-wlr
        #   ];
        #};
      };
      laptop = { ... }: {
        hardware.sensor.iio.enable = true;
      };
      pipewire = { lib, ... }: {
        services.pipewire = {
          enable = true;
          alsa.enable = lib.mkDefault false;
          alsa.support32Bit = lib.mkDefault false;
          pulse.enable = true;
          jack.enable = true;
          wireplumber.enable = true;

          # Copied from: https://forum.level1techs.com/t/nixos-vfio-pcie-passthrough/130916/4
          socketActivation = true;
        };
      };

      core = { pkgs, lib, options, ...}: let
        # See https://nixos.wiki/wiki/Sway
        configure-gtk = pkgs.writeTextFile {
          name = "configure-gtk";
          destination = "/bin/configure-gtk";
          executable = true;
          text = let
            schema = pkgs.gsettings-desktop-schemas;
            datadir = "${schema}/share/gsettings-schemas/${schema.name}";
          in ''
            export XDG_DATA_DIRS=${pkgs.nautilus}/share/gsettings-schemas/${pkgs.nautilus.name}:${datadir}:$XDG_DATA_DIRS

            export PATH="${lib.makeBinPath [pkgs.glib]}:$PATH"
            
            gnome_schema=org.gnome.desktop.interface

            gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark'
            gsettings set org.gnome.desktop.interface gtk-theme 'Orchis-Green:dark'
            # Add for good measure. See: https://wiki.hyprland.org/FAQ/#gtk-settings-no-work--whatever

            gsettings set org.gnome.desktop.interface cursor-theme 'phinger-cursors-dark'
            gsettings set org.gnome.desktop.interface cursor-blink false

            gsettings set org.gnome.desktop.interface color-scheme prefer-dark

            # gsettings set org.gnome.nautilus.preferences sort-directories-first true
          '';
        };
      in {
        imports = [
            self.nixosModules.barebones
            self.nixosModules.darkman-geoclue
            # inputs.hyprland.nixosModules.default
            self.nixosModules.base
            self.nixosModules.text-to-speech
            ./shared/binary-caching.nix
            # Merged to upstream (see: https://github.com/NixOS/nixpkgs/pull/293564), and so the following is no longer needed.
            # inputs.nix-gaming.nixosModules.steamCompat
        ];


        # programs.hyprland.package = inputs.hyprland.packages.${pkgs.system}.default;

        nixpkgs.overlays = [
          # inputs.nixpkgs-wayland.overlays.default
          # inputs.hyprland.overlays.default
        ];

        #programs.captive-browser.enable = true;
        #programs.captive-browser.interface = "wlan0";

        # See: https://superuser.com/questions/904331/how-does-btrfs-scrub-work-and-what-does-it-do
        # Should probably go in an FS module
        services.btrfs.autoScrub.enable = true;
        
        # Makes sharing with Windows storage devices easier
        boot.supportedFilesystems = [ "ntfs" ];


        nix.gc = {
          dates = "weekly";
          persistent = true;
        };

        # See: https://github.com/NixOS/nixpkgs/issues/16327
        # Also: https://github.com/NixOS/nixpkgs/issues/197188#issuecomment-1320990068
        services.gnome.at-spi2-core.enable = true;
        services.libinput = {
           
            enable = true;

            mouse = {
              accelProfile = "flat";
            };

            touchpad = {
              accelProfile = "adaptive";
            };
          
        };

                # See: https://wiki.archlinux.org/title/PipeWire#xdg-desktop-portal-wlr
        # See: https://nixos.wiki/wiki/Sway#Using_NixOS
        # As per https://github.com/hyprwm/Hyprland/blob/f23455e592bca14e0abd9249de467cc71cd2850e/nix/module.nix#L88, this is turned on by Hyprland itself
        # ^ Update: But for file choosers xdg-desktop-portal-gtk is needed
        xdg.portal = {
           xdgOpenUsePortal = true;
           enable = true;
          wlr.enable = false;
           extraPortals = [
              # pkgs.xdg-desktop-portal-hyprland

              # 2023-04-26: Commented out because of the following
              # See: https://wiki.hyprland.org/Useful-Utilities/Hyprland-desktop-portal/
              # "It’s recommended to uninstall any other portal implementations to avoid conflicts with the -hyprland or -wlr ones. -kde and -gnome are known to cause issues."
              # 2023-07-03: Uncommented because
              # a) It stops vite working - More or less confirmed this is the case
              # b) The Hyprland doco actually says "Only -gtk will work with -hyprland or -wlr on Hyprland.". See: https://wiki.hyprland.org/Useful-Utilities/Hyprland-desktop-portal/#debugging
              # c) I remember I orginally uncommented because of VSCode kept crashing but that's since been fixed by changing the title bar from native to custom
              pkgs.xdg-desktop-portal-gtk
              # Saw this declared in: https://discourse.nixos.org/t/xdg-desktop-portal-not-working-on-wayland-while-kde-is-installed/20919
              #wayland-pkgs.xdg-desktop-portal-wlr
           ];
            config = {
              common.default = [
                # Hyprland isn't being selected ATM
                "hyprland"
                # See: https://github.com/flatpak/xdg-desktop-portal/issues/1111
                # Turns out the ordering here won't actually do anything (for now)
                "gtk"
                # "wlr"
              ];
              Hyprland = {
                default = [
                  "hyprland"
                  # See: https://github.com/flatpak/xdg-desktop-portal/issues/1111
                  # Turns out the ordering here won't actually do anything (for now)
                  "gtk"
                  # "wlr"
                ];
              };
            };
            configPackages = [
              # pkgs.xdg-desktop-portal-hyprland
              pkgs.xdg-desktop-portal-gtk
              # pkgs.xdg-desktop-portal-wlr
            ];
        };
        
        environment.systemPackages = [
          configure-gtk

          # Note: Tried nixpkgs-wayland but found it to be more unstable since it uses non-released versions
          pkgs.wl-clipboard
          pkgs.awww
          # Replaces wofi (effectively unmaintained). fuzzel is a drop-in for the
          # `--dmenu` usage in hypr/hyprland.conf and is considerably faster
          pkgs.fuzzel
          pkgs.grim
          pkgs.slurp
          pkgs.imv
          #wayland-pkgs.sway-unwrapped
          pkgs.mako

          pkgs.eww

          # inputs.helix.packages.${pkgs.system}.default

          # For iOS devices
          pkgs.libimobiledevice
          pkgs.ifuse 

          pkgs.libinput-gestures
        ] ++ import ./linux/apps.nix { inherit pkgs; };

        programs = {
          firefox = {
            enable = true;
          };
          git = {
            enable = true;
            lfs.enable = true;
          };
          neovim = {
            enable = true;
          };
          zsh = {
            enable = true;
          };
          fish = {
            enable = true;
          };
        };

        # For automounting disks
        services.udisks2.enable = true;


        programs.steam = {
          enable = true;
          extraCompatPackages = [
            # add the packages that you would like to have in Steam's extra compatibility packages list
            # pkgs.luxtorpeda
            pkgs.proton-ge-bin
            # The following is no longer needed. See: https://github.com/NixOS/nixpkgs/pull/296009
            # inputs.nix-gaming.packages.${pkgs.system}.proton-ge
            # etc.
          ];
        };

        services.udev.packages = [
          # Apparently no longer needed:
          # pkgs.android-udev-rules
        ];

        systemd.services.libvirtd-config.script = lib.mkAfter ''
          #rm /var/lib/libvirt/qemu/networks/autostart/default.xml
        '';
        environment.sessionVariables = {
          # See: https://wiki.archlinux.org/title/Cursor_themes
          XCURSOR_THEME = "phinger-cursors-dark";
          XCURSOR_SIZE = "24";

          # Enable if you want to unbind and rebind secondary GPU cards easily 
          # Hyprland attaches processes to other GPUs too
          #WLR_DRM_DEVICES="/dev/dri/card0";

          # See: https://nixos.org/manual/nixos/stable/release-notes.html#sec-release-22.05-notable-changes
          # It auto enables Wayland flags for Electron apps
          NIXOS_OZONE_WL = "1";


          # For whatever reason nautilus won't respect my theme without this
          # GTK_THEME = "Orchis-Green:dark";

          MOZ_ENABLE_WAYLAND = "1";
          # I haven't tested this but supposedly improves touchscreen support. See https://nixos.wiki/wiki/Firefox
          MOZ_USE_XINPUT2 = "1";

          # See https://discourse.nixos.org/t/how-to-reload-mime-database-after-update-gtk-application-crashes-on-icon-load/14152/3
          # Appears to make final pickers work properly (although chooses one I wouldn't expect)
          #QT_QPA_PLATFORMTHEME="xdgdesktopportal";
        };

        # See: https://nixos.wiki/wiki/PipeWire
        security.rtkit.enable = true;
        
        services.usbmuxd = {
          enable = true;
          # usbmuxd2 doesn't seem to be maintained
          # package = pkgs.usbmuxd2;
        };
        # services.udev.extraRules = ''
        #   ACTION!="add|remove", GOTO="end"
        #   SUBSYSTEM!="usb", GOTO="end"

        #   # Detect type of iPhoneOS it is
        #     ENV{PRODUCT}=="5ac/129[1369e]/*", ENV{INTERFACE}=="255/*", ENV{dir_name}="iPod"
        #     ENV{PRODUCT}=="5ac/12[a9][02478]/*", ENV{INTERFACE}=="255/*", ENV{dir_name}="iPhone"
        #     ENV{PRODUCT}=="5ac/129[a]/*", ENV{INTERFACE}=="255/*", ENV{dir_name}="iPad"

        #     ATTR{idVendor}=="05ac", ATTR{idProduct}=="129[1369e]", ENV{dir_name}="iPod"
        #     ATTR{idVendor}=="05ac", ATTR{idProduct}=="12/nix/store/idc4rd6ryxg5pfkc3j5i99kn7s7yhaww-sudo-1.9.14p3/bin/sudo /nix/store/3acmz0y6v5y22kkivp798wz6yaggbyxw-util-linux-2.39.2-bin/bin/umount -l '/media/iPhone'[a9][02478]", ENV{dir_name}="iPhone"
        #     ATTR{idVendor}=="05ac", ATTR{idProduct}=="129[a]", ENV{dir_name}="iPad"

        #   # mount the device on add
        #     ACTION=="add", ATTR{idVendor}=="05ac", ATTR{idProduct}=="12[9a][0-9a-f]", \
        #       RUN+="${pkgs.uutils-coreutils}/bin/uutils-mkdir -m 0777 -p '/media/%E{dir_name}'", \
        #       RUN+="${pkgs.ifuse}/bin/ifuse /media/%E{dir_name}"

        #   # unmount the device on remove
        #     ACTION=="remove", ENV{PRODUCT}=="5ac/12[a9][0-9a-f]/*", ENV{INTERFACE}=="255/*", \
        #       RUN+="${pkgs.sudo}/bin/sudo ${pkgs.util-linux}/bin/umount -l '/media/%E{dir_name}'", \
        #       RUN+="${pkgs.uutils-coreutils}/bin/uutils-rmdir '/media/%E{dir_name}'"

        #   LABEL="end"

        #   # See: https://wiki.archlinux.org/title/laptop#Hibernate_on_low_battery_level
        #   # Suspend the system when battery level drops to 5% or lower
        #   SUBSYSTEM=="power_supply", ATTR{status}=="Discharging", ATTR{capacity}=="[0-5]", RUN+="${pkgs.systemd}/bin/systemctl hibernate"
        # '';
        # https://github.com/seqizz/nixos-config/blob/1eabfb0348c44e7aabca49c35d6282ac9e9fb230/modules/laptop/iphone.nix#L3
        

        services.pipewire = {
          enable = true;
          # alsa.enable = false;
          # alsa.support32Bit = false;
          alsa.enable = true;
          alsa.support32Bit = true;
          pulse.enable = true;
          jack.enable = true;
          wireplumber.enable = true;

          # Copied from: https://forum.level1techs.com/t/nixos-vfio-pcie-passthrough/130916/4
          socketActivation = true;
        };

        programs.dconf.enable = true;

        services.gvfs.enable = true;

        services.openssh = {
          enable = true;
        };
        
        # nm-applet is started as a Home Manager user service instead - see
        # shared/home-manager/modules/linux-desktop.nix
      };
      default = { config, pkgs, lib, options, ... }: {
        imports = [
            self.nixosModules.core
        ];

        nixpkgs.overlays = [
          # inputs.nice-overlays.overlays.default
        ];

        #virtualisation.docker.enable = true;
        #virtualisation.docker.storageDriver = "btrfs";
      };
    };
  };
}
