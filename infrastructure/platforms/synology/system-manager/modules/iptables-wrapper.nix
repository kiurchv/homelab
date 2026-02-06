{ lib, pkgs, ... }:

let
  # Create an iptables wrapper that strips --comment flags
  # This works around the missing xt_comment kernel module on Synology DSM
  iptablesWrapper = pkgs.writeShellScriptBin "iptables" ''
    # Find the real iptables-legacy binary
    REAL_IPTABLES="${pkgs.iptables-legacy}/bin/iptables"

    # Filter arguments to remove comment-related flags
    FILTERED_ARGS=()
    SKIP_NEXT=false

    for arg in "$@"; do
      if [ "$SKIP_NEXT" = true ]; then
        SKIP_NEXT=false
        continue
      fi

      case "$arg" in
        --comment)
          # Skip this flag and the next argument (the comment text)
          SKIP_NEXT=true
          ;;
        -m)
          # Peek at next argument to see if it's "comment"
          # We'll handle this in the next iteration
          FILTERED_ARGS+=("$arg")
          ;;
        comment)
          # If previous arg was -m, remove it and skip this
          if [ "''${#FILTERED_ARGS[@]}" -gt 0 ] && [ "''${FILTERED_ARGS[-1]}" = "-m" ]; then
            unset 'FILTERED_ARGS[-1]'
          else
            FILTERED_ARGS+=("$arg")
          fi
          ;;
        *)
          FILTERED_ARGS+=("$arg")
          ;;
      esac
    done

    # Execute real iptables with filtered arguments
    exec "$REAL_IPTABLES" "''${FILTERED_ARGS[@]}"
  '';

  # Create wrapper for iptables-save
  iptablesSaveWrapper = pkgs.writeShellScriptBin "iptables-save" ''
    exec "${pkgs.iptables-legacy}/bin/iptables-save" "$@"
  '';

  # Create wrapper for iptables-restore
  iptablesRestoreWrapper = pkgs.writeShellScriptBin "iptables-restore" ''
    exec "${pkgs.iptables-legacy}/bin/iptables-restore" "$@"
  '';

  # Combine all wrappers into a single package
  iptablesWrapperPackage = pkgs.symlinkJoin {
    name = "iptables-wrapper";
    paths = [
      iptablesWrapper
      iptablesSaveWrapper
      iptablesRestoreWrapper
    ];
  };

in
{
  # Export the wrapper package for use in other modules
  options = {
    networking.iptablesWrapper = lib.mkOption {
      type = lib.types.package;
      default = iptablesWrapperPackage;
      description = "iptables wrapper package that strips comment flags";
    };
  };
}
