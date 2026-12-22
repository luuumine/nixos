{ lib, ... }:

let
  fleet = import ../fleet.nix { inherit lib; };
  backend = fleet.luminadel;
  local = fleet.luminet;
  public = lib.filterAttrs (_: service: service.public) backend.services;
  private = lib.filterAttrs (_: service: !service.public) backend.services;
  upstream = "${backend.address}:${toString backend.proxyPort}";
in
{
  lumine.network.caddy = {
    enable = true;
    public = true;
    private.nodes = lib.mapAttrs (_: service: {
      inherit (service) domain;
      inherit upstream;
    }) private;
  };

  services.caddy.virtualHosts =
    lib.mapAttrs' (
      _: service:
      lib.nameValuePair service.domain {
        extraConfig = "reverse_proxy ${upstream}";
      }
    ) public
    // lib.mapAttrs' (
      _: service:
      lib.nameValuePair service.domain {
        extraConfig = "reverse_proxy 127.0.0.1:${toString service.port}";
      }
    ) local.services;
}
