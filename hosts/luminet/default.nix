{ lib, ... }:

let
  fleet = import ../fleet.nix { inherit lib; };
  services = fleet.luminet.services;
in
{
  imports = [
    ./hardware.nix
    ./disko.nix
    ./caddy.nix
  ];

  lumine = {
    initrd-ssh = {
      enable = true;
      port = 49152;
      networkDrivers = [
        "r8169"
        "igc"
      ];
    };

    user.name = "lumine";
    system = {
      enable = true;
      hostname = "luminet";
      gpus = {
        intel-igpu = {
          brand = "intel";
          path = "/dev/dri/by-path/pci-0000:00:02.0-render";
        };
      };
    };

    nix.enable = true;

    network = {
      router = {
        enable = true;
        reservations =
          lib.mapAttrs
            (_: host: {
              inherit (host) address macAddress vlan;
            })
            (
              lib.getAttrs [
                "luminadel"
                "luminix"
                "pixel9a"
                "wr3000h"
              ] fleet
            );
        forwards = lib.mapAttrs (_: port: {
          address = fleet.luminadel.address;
          outbound = fleet.luminadel.vlan;
          inherit port;
        }) fleet.luminadel.tcpForwards;

        wan.interface = {
          # I225-V, uses igc
          name = "wan";
          MACAddress = "a0:1e:0b:13:b5:bc";
        };
        lan = {
          interface = {
            # RTL8125, uses r8169
            name = "lan";
            MACAddress = "a0:1e:0b:13:b5:bd";
          };
          # temporary
          ip = "10.67.0.1";
          prefixLength = 24;
          dhcpStart = "10.67.0.100";
          dhcpEnd = "10.67.0.200";
        };
        vlans = {
          # l3 vlan policy. inter-vlan traffic is allowed as it's l2 and not router
          admin = {
            id = 10;
            ip = "10.67.10.1";
            dhcp.start = "10.67.10.100";
            dhcp.end = "10.67.10.200";
            firewall.allowVlans = [
              "trusted"
              "iot"
              "guests"
            ];
          };
          trusted = {
            id = 30;
            ip = "10.67.30.1";
            dhcp.start = "10.67.30.100";
            dhcp.end = "10.67.30.200";
            firewall.allowVlans = [ ];
          };
          iot = {
            id = 50;
            ip = "10.67.50.1";
            dhcp.start = "10.67.50.100";
            dhcp.end = "10.67.50.200";
            firewall.allowVlans = [ ];
          };
          guests = {
            id = 100;
            ip = "10.67.100.1";
            dhcp.start = "10.67.100.100";
            dhcp.end = "10.67.100.200";
            firewall.allowVlans = [ ];
          };
        };
        servers = [
          "1.1.1.1"
          "/vpn.luuumine.com/100.100.100.100"
        ];
      };
      headscale = {
        enable = true;
        port = services.headscale.port;
      };
      ssh.enable = true;
      tailscale.enable = true;
    };

    shell.enable = true;
    starship = {
      enable = true;
      theme = {
        username = "bold cyan";
        symbol = "bold yellow";
        hostname = "bold cyan";
        directory = "bold blue";
      };
    };
    git.enable = true;
    nvim.enable = true;

    services.gatus = {
      enable = true;
      inherit (services.gatus) domain port;
      pingTargets = [
        "luminet.vpn.luuumine.com"
        "luminadel.vpn.luuumine.com"
        "luminode.vpn.luuumine.com"
      ];
    };
  };
}
