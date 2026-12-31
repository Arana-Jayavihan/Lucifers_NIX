# Host-specific options for `gondor` (PC: amd CPU + nvidia GPU).
# Merged on top of the shared ../../options.nix by the flake.
{
  hostname = "gondor";

  # Hardware / drivers
  cpuType = "amd";
  gpuType = "nvidia";

  # Only needed for hybrid (intel-nvidia) systems; harmless otherwise.
  nvidia-bus-id = "PCI:1:0:0";
  amd-bus-id = "PCI:14:0:0";

  # Kernel: default, latest, lqx, unstable, xanmod, zen
  # `latest` (7.3.x on 26.05) can't be used while the channel ships nvidia-open
  # 595.71.05 -- see config/system/kernel/unstable.nix.
  theKernel = "unstable";

  # Per-host feature flags
  laptop = false;
  ollama = true;
  wine = true; # Wine, winetricks and Lutris
  browser = "firefox-nightly";
  localHWClock = false;

  # Monitors (consumed by config/home/hyprland.nix). Each attrset maps directly
  # to a hl.monitor({...}) call; any keys you add (e.g. cm, transform) are passed
  # through. The entry with output = "" is the catch-all for unlisted outputs.
  #
  # Match the monitor by description ("desc:<make> <model> <serial>", see
  # `hyprctl monitors`), not by connector name. The kernel numbers DP connectors
  # across BOTH GPUs (Radeon iGPU + RTX 5070) in driver probe order, so this
  # monitor flips between DP-3 and DP-6 across builds/boots; a name-based rule
  # then misses and the catch-all drops it to 60 Hz. `desc:` is a prefix match.
  monitors = [
    { output = "desc:ViewSonic Corporation VX2779 Series XZK245000587"; mode = "1920x1080@144"; position = "0x0"; scale = 1; }
    { output = ""; mode = "preferred"; position = "auto"; scale = 1; }
  ];

  # Which workspaces are bound to which monitor (hl.workspace_rule).
  # Single-monitor host: nothing to route. If you add one, key it by
  # "desc:..." as above rather than "DP-n".
  workspaceMonitors = { };

  # Host-specific packages: lists of nixpkgs attribute paths (dotted paths such
  # as "jetbrains.idea-community" are allowed). Resolved against the system pkgs.
  systemPackages = [ ];
  userPackages = [ ];

  # Host-specific modules to enable: dotted NixOS option paths, each gets
  # `.enable = true` (e.g. "services.tailscale", "programs.steam").
  enableModules = [ "services.hardware.openrgb" "programs.coolercontrol" ];
}
