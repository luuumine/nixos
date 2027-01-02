{ lib }:

let
  inherit (lib) mkOption types;

  serviceType = types.submodule {
    options = {
      domain = mkOption {
        type = types.str;
        description = "hostname used to reach the service";
      };
      public = mkOption {
        type = types.bool;
        default = false;
        description = "whether the web service is accessible without tailscale";
      };
      proxyHandled = mkOption {
        type = types.bool;
        default = false;
        description = "whether the service module configured the backend caddy route itself";
      };
      port = mkOption {
        type = types.nullOr types.port;
        default = null;
        description = "application port, or null for a locally served site";
      };
    };
  };
in
types.submodule {
  options = {
    address = mkOption { type = types.str; };
    vlan = mkOption {
      type = types.str;
      description = "the vlan the host is attached to (a vlans.<name> attribute)";
    };
    macAddress = mkOption {
      type = types.nullOr types.str;
      default = null;
    };
    proxyPort = mkOption {
      type = types.nullOr types.port;
      default = null;
    };
    tcpForwards = mkOption {
      type = types.attrsOf types.port;
      default = { };
    };
    services = mkOption {
      type = types.attrsOf serviceType;
      default = { };
    };
  };
}
