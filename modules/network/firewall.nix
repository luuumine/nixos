{ config, lib, ... }:

let
  cfg = config.lumine.network.firewall;
  listener = lib.types.submodule {
    options = {
      address = lib.mkOption { type = lib.types.str; };
      source = lib.mkOption { type = lib.types.str; };
      port = lib.mkOption { type = lib.types.port; };
    };
  };
in
{
  options.lumine.network.firewall = {
    localOnlyTCPPorts = lib.mkOption {
      type = lib.types.listOf lib.types.port;
      default = [ ];
      description = "tcp ports accessible only from local processes";
    };
    restrictedIPv4TCPListeners = lib.mkOption {
      type = lib.types.listOf listener;
      default = [ ];
      description = "ipv4 tcp listeners restricted to a source address";
    };
  };

  config = {
    assertions = lib.optionals (cfg.localOnlyTCPPorts != [ ] || cfg.restrictedIPv4TCPListeners != [ ]) [
      {
        assertion = config.networking.firewall.enable;
        message = "Restricted TCP listeners require the firewall to be enabled.";
      }
      {
        assertion = !config.networking.nftables.enable && config.networking.firewall.backend == "iptables";
        message = "Restricted TCP listeners require the iptables firewall.";
      }
      {
        assertion = builtins.all (
          port: !(builtins.elem port config.networking.firewall.allowedTCPPorts)
        ) cfg.localOnlyTCPPorts;
        message = "A local-only TCP port is also allowed by the firewall.";
      }
      {
        assertion =
          let
            addresses = map (entry: "${entry.address}:${toString entry.port}") cfg.restrictedIPv4TCPListeners;
          in
          builtins.length addresses == builtins.length (lib.unique addresses);
        message = "Each restricted TCP listener must have a unique address and port.";
      }
      {
        assertion = builtins.all (
          entry: !(builtins.elem entry.port cfg.localOnlyTCPPorts)
        ) cfg.restrictedIPv4TCPListeners;
        message = "A restricted TCP listener cannot use a local-only port.";
      }
    ];

    networking.firewall.extraCommands =
      lib.mkIf (cfg.localOnlyTCPPorts != [ ] || cfg.restrictedIPv4TCPListeners != [ ])
        ''
          ${lib.concatMapStringsSep "\n" (entry: ''
            iptables -w -I nixos-fw 1 -d ${lib.escapeShellArg entry.address} \
              -p tcp --dport ${toString entry.port} -j DROP
            iptables -w -I nixos-fw 1 -s ${lib.escapeShellArg entry.source} \
              -d ${lib.escapeShellArg entry.address} -p tcp \
              --dport ${toString entry.port} -j nixos-fw-accept
          '') cfg.restrictedIPv4TCPListeners}
          # Tailscale can accept input before nixos-fw.
          iptables -w -t mangle -N lumine-local-only
          ${lib.optionalString config.networking.enableIPv6 "ip6tables -w -t mangle -N lumine-local-only"}
          ${lib.concatMapStringsSep "\n" (entry: ''
            iptables -w -t mangle -A lumine-local-only ! -s ${lib.escapeShellArg entry.source} \
              -d ${lib.escapeShellArg entry.address} -p tcp --dport ${toString entry.port} -j DROP
          '') cfg.restrictedIPv4TCPListeners}
          ${lib.concatMapStringsSep "\n" (port: ''
            iptables -w -t mangle -A lumine-local-only ! -i lo -m addrtype --dst-type LOCAL \
              -p tcp --dport ${toString port} -j DROP
            ${lib.optionalString config.networking.enableIPv6 ''
              ip6tables -w -t mangle -A lumine-local-only ! -i lo -m addrtype --dst-type LOCAL \
                -p tcp --dport ${toString port} -j DROP
            ''}
          '') cfg.localOnlyTCPPorts}
          iptables -w -t mangle -I PREROUTING 1 -j lumine-local-only
          ${lib.optionalString config.networking.enableIPv6 "ip6tables -w -t mangle -I PREROUTING 1 -j lumine-local-only"}
        '';

    networking.firewall.extraStopCommands =
      lib.mkIf
        (
          config.networking.firewall.enable
          && !config.networking.nftables.enable
          && config.networking.firewall.backend == "iptables"
        )
        ''
          for ipt in iptables ${lib.optionalString config.networking.enableIPv6 "ip6tables"}; do
            if "$ipt" -w -t mangle -S lumine-local-only >/dev/null 2>&1; then
              if "$ipt" -w -t mangle -C PREROUTING -j lumine-local-only >/dev/null 2>&1; then
                "$ipt" -w -t mangle -D PREROUTING -j lumine-local-only
              fi
              "$ipt" -w -t mangle -F lumine-local-only
              "$ipt" -w -t mangle -X lumine-local-only
            fi
          done
        '';
  };
}
