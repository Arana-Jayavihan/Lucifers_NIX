{ config, lib, pkgs, inputs, username, hostname, pkgs-unstable, opt, ... }:

let
  inherit (opt)
    theLocale theTimezone gitUsername
    theShell theLCVariables theKBDLayout flakeDir
    httpProxy socksProxy firewallPorts useFirewall;
  gdk = pkgs.google-cloud-sdk.withExtraComponents (with pkgs.google-cloud-sdk.components; [
    gke-gcloud-auth-plugin
  ]);
in
{
  imports =
    [
      # Per-host hardware is injected by the flake (hosts/<host>/hardware.nix)
      ./config/system
    ];

  # Enable networking
  networking.hostName = "${hostname}"; # Define your hostname
  networking.networkmanager.enable = true;
  networking.proxy.default = "${socksProxy}";
  networking.proxy.allProxy = "${socksProxy}";
  networking.proxy.rsyncProxy = "${socksProxy}";
  networking.proxy.httpProxy = "${httpProxy}";
  networking.proxy.httpsProxy = "${httpProxy}";
  networking.proxy.ftpProxy = "${httpProxy}";

  networking.nameservers = [ "165.22.52.204" ];

  networking.extraHosts = ''
    165.22.52.204  simple-web.me
  '';
  environment.etc.hosts.mode = "0644";

  #Firewall
  networking.firewall.enable = useFirewall;
  networking.firewall.trustedInterfaces = [ "tailscale0" ];
  networking.firewall.allowedTCPPorts =
    if useFirewall == true
    then firewallPorts
    else [ ];

  # Set your time zone
  time.timeZone = "${theTimezone}";

  # Select internationalisation properties
  i18n.defaultLocale = "${theLocale}";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "${theLCVariables}";
    LC_IDENTIFICATION = "${theLCVariables}";
    LC_MEASUREMENT = "${theLCVariables}";
    LC_MONETARY = "${theLCVariables}";
    LC_NAME = "${theLCVariables}";
    LC_NUMERIC = "${theLCVariables}";
    LC_PAPER = "${theLCVariables}";
    LC_TELEPHONE = "${theLCVariables}";
    LC_TIME = "${theLCVariables}";
  };
  console.keyMap = "${theKBDLayout}";

  # Define a user account.
  users = {
    mutableUsers = true;
    users."${username}" = {
      homeMode = "755";
      isNormalUser = true;
      description = "${gitUsername}";
      extraGroups = [ "networkmanager" "wheel" "libvirtd" "docker" "audio" "pulse-access" "qemu-libvirtd" "kvm" "wireshark" "video" ];
      shell = pkgs.${theShell};
      ignoreShellProgramCheck = true;
      packages = (with pkgs; [
        bun
        gcc
        openssl
        netcat
        gnupg
        railway
        ghidra
        jdk
        nmap
        gobuster
        metasploit
        dex2jar
        android-tools
        tshark
        inetutils
        netdiscover
        exiftool
        hexedit
        binwalk
        dig
        stunnel
        enum4linux-ng
        openvpn
        zip
        mangohud
        protonup-qt
        tcptraceroute
        hyprpicker
        dbgate
        android-studio
        gdk
        litemdview
        burpsuite
        awscli2
        morph
        ssm-session-manager-plugin
        caido-desktop
        google-chrome
        # codex: use the stable build (0.171.0 on 26.11) — it is cached, whereas
        # unstable's builds have been uncached and failed to build from source
        # (aws-lc-sys). openai/codex's own flake can't build either (stale rust).
        codex
        #STABLE_USER
      ])

      ++

      # Wine/Lutris: per-host, toggled by `wine` in hosts/<host>/options.nix.
      lib.optionals opt.wine (with pkgs; [
        lutris
        wine64
        wineWow64Packages.waylandFull
        winetricks
        wineWow64Packages.stable
      ])

      ++

      (with pkgs-unstable; [
        qbittorrent
        xz
        sysstat
        dmidecode
        textsnatcher
        hdparm
        pwninit
        gef
        patchelf
        scrcpy
        sqlmap
        exploitdb
        apktool
        frida-tools
        virtiofsd
        spice-gtk
        cbonsai
        peaclock
        nixpkgs-fmt
        csvlens
        postman
        marktext
        cava
        jadx
        libguestfs
        wev
        postgresql_17
        prisma
        screen
        jq
        tmux
        ungoogled-chromium
        #USER_PKG
      ])

      ++

      [
        # From flake inputs (not nixpkgs): rscode, VS Code rebuilt in Rust.
        inputs.rscode.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];
    };
  };

  environment.variables = {
    FLAKE = "${flakeDir}";
    POLKIT_BIN = "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";
  };

  environment.systemPackages = (with pkgs; [
    curl
    git
    pciutils
    wget
    file
    nasm
    inetutils
    tcpdump
    parted
    pulseaudioFull
    pavucontrol
    pulseeffects-legacy
    alsa-utils
    htop
    btop
    libvirt
    polkit_gnome
    lm_sensors
    unzip
    unrar
    libnotify
    v4l-utils
    ydotool
    wl-clipboard
    socat
    lsd
    lshw
    pkg-config
    meson
    gnumake
    ninja
    go
    nodejs_latest
    brightnessctl
    toybox
    virt-viewer
    swappy
    ripgrep
    appimage-run
    networkmanagerapplet
    yad
    playerctl
    nh
    fastfetch
    libcec
    zoxide
    gparted
    aircrack-ng
    ntfs3g
    proxychains-ng
    #STABLE_SYSTEM 
  ])

  ++

  (with pkgs-unstable; [
    #SYSTEM_PKG
  ]);

  fonts = {
    enableDefaultPackages = true;
    packages = with pkgs; [
      ubuntu-classic
      nerd-fonts.jetbrains-mono
      font-awesome
      noto-fonts-color-emoji
      material-icons
    ];
    fontDir = {
      enable = true;
    };
  };

  environment.shells = with pkgs; [ zsh ];
  environment.etc."ppp/options".text = "ipcp-accept-remote";

  virtualisation.docker.enable = true;
  virtualisation.virtualbox.host.enable = false;
  virtualisation.vmware.host.enable = false;
  virtualisation.waydroid = {
    enable = true;
    package = pkgs-unstable.waydroid-nftables;
  };


  # Optimization settings and garbage collection automation
  nix = {
    settings = {
      auto-optimise-store = true;
      experimental-features = [ "nix-command" "flakes" ];
      substituters = [
        "https://hyprland.cachix.org"
        "https://nix-community.cachix.org"
      ];
      trusted-public-keys = [
        "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      ];
    };
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 7d";
    };
  };

  system.stateVersion = "23.11";
}
