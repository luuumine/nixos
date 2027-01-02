{ config, lib, ... }:

let
  cfg = config.lumine.network.router;
in
{
  options.lumine.network.router.vlans = lib.mkOption {
    default = { };
    type = lib.types.attrsOf (
      lib.types.submodule {
        options = {
          id = lib.mkOption {
            type = lib.types.ints.between 1 4094;
            description = "the 802.1Q vlan id";
          };
          ip = lib.mkOption {
            type = lib.types.str;
            example = "10.67.10.1";
            description = "the router's gateway address on the vlan";
          };
          prefixLength = lib.mkOption {
            type = lib.types.int;
            default = 24;
            description = "the subnet prefix length";
          };
          dhcp = {
            start = lib.mkOption {
              type = lib.types.str;
              example = "10.67.10.100";
              description = "the first address of the vlan's dhcp pool";
            };
            end = lib.mkOption {
              type = lib.types.str;
              example = "10.67.10.200";
              description = "the last address of the vlan's dhcp pool";
            };
          };
          firewall = {
            wan = lib.mkOption {
              type = lib.types.bool;
              default = true;
              description = "whether this vlan may reach the wan";
            };
            allowVlans = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              default = [ ];
              description = "vlans this vlan may initiate connections to";
            };
          };
        };
      }
    );
    description = "vlan segments the router serves on the lan trunk";
  };

  config = lib.mkIf cfg.enable {
    # vlan netdevs + VLAN= entries on the trunk
    networking.vlans = lib.mapAttrs (_: vlan: {
      id = vlan.id;
      interface = cfg.lan.interface.name;
    }) cfg.vlans;

    # gateway address for each vlan
    networking.interfaces =
      lib.mapAttrs (_: vlan: {
        ipv4.addresses = [
          {
            address = vlan.ip;
            prefixLength = vlan.prefixLength;
          }
        ];
      }) cfg.vlans
      // {
        ${cfg.lan.interface.name} = { };
      };
  };
}
