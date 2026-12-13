{ pkgs, ... }:

pkgs.writeShellScriptBin "clipwipe" ''
  set -euo pipefail

  # Wipe sensitive data (passwords, tokens, etc.) from the Wayland clipboard.
  # Clears BOTH the regular clipboard and the "primary" (middle-click) selection.
  #   clipwipe            wipe both selections now
  #   clipwipe --after N  wipe now AND again after N seconds (in case you forget)
  case "''${1:-}" in
    -h|--help)
      echo "Usage: clipwipe [--after SECONDS]"
      echo "  (no args)       wipe clipboard + primary selection now"
      echo "  --after N       also schedule another wipe N seconds from now"
      exit 0 ;;
  esac

  wipe() {
    # '|| true' so a wipe still counts as success even if one selection is
    # already empty (wl-copy --clear can exit non-zero with no selection owner).
    ${pkgs.wl-clipboard}/bin/wl-copy --clear || true
    ${pkgs.wl-clipboard}/bin/wl-copy --primary --clear || true
  }

  wipe

  if [ "''${1:-}" = "--after" ] && [ -n "''${2:-}" ]; then
    # Detached timer so it survives this script exiting; re-runs the wipe.
    ${pkgs.systemd}/bin/systemd-run --user --quiet \
      --on-active="''${2}" --timer-property=AccuracySec=1s \
      ${pkgs.wl-clipboard}/bin/wl-copy --clear || true
    ${pkgs.libnotify}/bin/notify-send -t 2000 "Clipboard wiped" "Will wipe again in ''${2}s." &
  else
    ${pkgs.libnotify}/bin/notify-send -t 2000 "Clipboard wiped" "Clipboard + primary selection cleared." &
  fi
''
