{ config, lib, ... }:

let
  cfg = config.lumine.network.router;
  types = import ../../types { inherit lib; };
  forwardType = lib.types.submodule {
    options = {
      address = lib.mkOption { type = lib.types.str; };
      port = lib.mkOption { type = lib.types.port; };
      outbound = lib.mkOption {
        type = lib.types.str;
        description = "the interface the forwarded traffic is delivered on, usually the vlan of the destination host";
      };
    };
  };
in
{
  options.lumine.network.router = {
    enable = lib.mkEnableOption "router";
    servers = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      example = [
        "1.1.1.1"
        "8.8.8.8"
      ];
      description = "the upstream dns servers to use";
    };
    wan = {
      interface = lib.mkOption {
        type = types.interface;
        example = "wan";
        description = "the interface to use for wan";
      };
    };
    lan = {
      interface = lib.mkOption {
        type = types.interface;
        description = "the internal interface serving the lan";
      };
      ip = lib.mkOption {
        type = lib.types.str;
        example = "192.168.1.1";
        description = "the router's raw IPv4 on the lan";
      };
      prefixLength = lib.mkOption {
        type = lib.types.int;
        default = 24;
        description = "the subnet prefix length";
      };
      dhcpStart = lib.mkOption {
        type = lib.types.str;
        example = "192.168.1.100";
        description = "the first IP address in the dhcp pool";
      };
      dhcpEnd = lib.mkOption {
        type = lib.types.str;
        example = "192.168.1.200";
        description = "the last IP address in the dhcp pool";
      };
    };
    forwards = lib.mkOption {
      default = { };
      type = lib.types.attrsOf forwardType;
      description = "tcp ports forwarded from the wan to internal hosts";
    };
    reservations = lib.mkOption {
      default = { };
      type = lib.types.attrsOf (
        lib.types.submodule {
          options = {
            address = lib.mkOption { type = lib.types.str; };
            macAddress = lib.mkOption { type = lib.types.str; };
            vlan = lib.mkOption {
              type = lib.types.str;
              description = "the vlan interface the reservation applies to";
            };
          };
        }
      );
      description = "dhcp reservations for internal hosts";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !config.networking.nftables.enable && config.networking.firewall.backend == "iptables";
        message = "the router forwarding filter requires the iptables firewall.";
      }
      {
        assertion = config.networking.firewall.enable;
        message = "the router requires the firewall to be enabled.";
      }
      {
        assertion = builtins.all (
          vlan: builtins.all (target: lib.hasAttr target cfg.vlans) vlan.firewall.allowVlans
        ) (lib.attrValues cfg.vlans);
        message = "vlans.<name>.firewall.allowVlans may only name existing vlans.";
      }
      {
        assertion = builtins.all (
          forward: forward.outbound == cfg.lan.interface.name || lib.hasAttr forward.outbound cfg.vlans
        ) (lib.attrValues cfg.forwards);
        message = "forwards.<name>.outbound must be the lan interface or an existing vlan.";
      }
    ];
    networking.networkmanager.enable = lib.mkForce false;
    systemd.network.enable = true;
    networking.useNetworkd = true;
    networking.useDHCP = false;
    systemd.network.wait-online.anyInterface = true;

    services.resolved.enable = false;

    networking.firewall.interfaces =
      lib.genAttrs ([ cfg.lan.interface.name ] ++ lib.attrNames cfg.vlans)
        (_: {
          allowedTCPPorts = [ 53 ];
          allowedUDPPorts = [
            53
            67
          ];
        });

    systemd.network.links = {
      "10-${cfg.wan.interface.name}" = {
        matchConfig.MACAddress = cfg.wan.interface.MACAddress;
        linkConfig.Name = cfg.wan.interface.name;
      };
      "11-${cfg.lan.interface.name}" = {
        matchConfig.MACAddress = cfg.lan.interface.MACAddress;
        linkConfig.Name = cfg.lan.interface.name;
      };
    };

    systemd.network.networks = {
      "10-${cfg.wan.interface.name}" = {
        matchConfig.Name = cfg.wan.interface.name;
        networkConfig.DHCP = "yes";
        dhcpV4Config.ClientIdentifier = "mac";
      };

      "11-${cfg.lan.interface.name}" = {
        matchConfig.Name = cfg.lan.interface.name;
        networkConfig = {
          Address = "${cfg.lan.ip}/${toString cfg.lan.prefixLength}";
          DHCP = "no";
        };
        linkConfig.RequiredForOnline = "no";
      };
    };

    networking.nat = {
      enable = true;
      externalInterface = cfg.wan.interface.name;
      internalInterfaces = [ cfg.lan.interface.name ] ++ lib.attrNames cfg.vlans;
      forwardPorts = lib.mapAttrsToList (_: forward: {
        proto = "tcp";
        sourcePort = forward.port;
        destination = "${forward.address}:${toString forward.port}";
      }) cfg.forwards;
      extraCommands =
        let
          wan = lib.escapeShellArg cfg.wan.interface.name;
          lan = lib.escapeShellArg cfg.lan.interface.name;
          allowed = lib.attrValues cfg.forwards;
          # inserted at pos 1 in reverse-order
          insert =
            rules: lib.concatMapStringsSep "\n" (rule: "iptables -w -I nixos-filter-forward 1 ${rule}") rules;
          pairRules =
            { from, to }:
            let
              fi = lib.escapeShellArg from;
              ti = lib.escapeShellArg to;
            in
            if builtins.elem to cfg.vlans.${from}.firewall.allowVlans then
              [ "-i ${fi} -o ${ti} -j ACCEPT" ]
            else
              [
                "-i ${fi} -o ${ti} -j DROP"
                "-i ${fi} -o ${ti} -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT"
              ];
          pairs = lib.filter (pair: pair.from != pair.to) (
            lib.flatten (
              lib.mapAttrsToList (from: _: lib.map (to: { inherit from to; }) (lib.attrNames cfg.vlans)) cfg.vlans
            )
          );
        in
        ''
          # pair rules
          ${insert (lib.flatten (map pairRules pairs))}

          # vlan -> wan
          ${insert (
            lib.flatten (
              lib.mapAttrsToList (
                name: vlan:
                lib.optionals (!vlan.firewall.wan) [
                  "-i ${lib.escapeShellArg name} -o ${wan} -j DROP"
                ]
              ) cfg.vlans
            )
          )}

          # wan -> vlan return
          ${insert (
            lib.flatten (
              lib.mapAttrsToList (
                name: _:
                let
                  vi = lib.escapeShellArg name;
                in
                [
                  "-i ${wan} -o ${vi} -j DROP"
                  "-i ${wan} -o ${vi} -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT"
                ]
              ) cfg.vlans
            )
          )}

          # rules for regular lan
          iptables -w -I nixos-filter-forward 1 -i ${wan} -o ${lan} -j DROP
          ${lib.concatMapStringsSep "\n" (forward: ''
            iptables -w -I nixos-filter-forward 1 -i ${wan} \
              -o ${lib.escapeShellArg forward.outbound} -p tcp \
              -d ${lib.escapeShellArg forward.address} --dport ${toString forward.port} \
              -m conntrack --ctstate DNAT -j ACCEPT
          '') allowed}
          iptables -w -I nixos-filter-forward 1 -i ${wan} -o ${lan} \
            -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
        '';
    };

    services.dnsmasq = {
      enable = true;
      settings = {
        server = cfg.servers;
        dhcp-host = lib.mapAttrsToList (
          _: host: "${host.macAddress},tag:${host.vlan},${host.address},24h"
        ) cfg.reservations;
        domain-needed = true;
        no-hosts = true;

        interface = [ cfg.lan.interface.name ] ++ lib.attrNames cfg.vlans;
        dhcp-range = [
          "tag:${cfg.lan.interface.name},${cfg.lan.dhcpStart},${cfg.lan.dhcpEnd},24h"
        ]
        ++ lib.mapAttrsToList (name: vlan: "tag:${name},${vlan.dhcp.start},${vlan.dhcp.end},24h") cfg.vlans;
        dhcp-option = [
          "tag:${cfg.lan.interface.name},option:router,${cfg.lan.ip}"
          "tag:${cfg.lan.interface.name},option:dns-server,${cfg.lan.ip}"
        ]
        ++ lib.flatten (
          lib.mapAttrsToList (name: vlan: [
            "tag:${name},option:router,${vlan.ip}"
            "tag:${name},option:dns-server,${vlan.ip}"
          ]) cfg.vlans
        );
        log-dhcp = true;
      };
    };
  };
}
