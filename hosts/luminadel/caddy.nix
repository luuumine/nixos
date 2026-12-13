{
  config,
  lib,
  pkgs,
  ...
}:

let
  fleet = import ../fleet.nix { inherit lib; };
  host = fleet.luminadel;
  services = host.services;
  port = toString host.proxyPort;
  proxyServices = lib.filterAttrs (
    _: service: service.port != null && !services.proxyHandled
  ) services;
  privateServices = lib.filterAttrs (_: service: !service.public && service.port != null) services;
  privatePorts = map (service: service.port) (lib.attrValues privateServices);
  siteAddress =
    name: service:
    if service.public then
      "http://${service.domain}:${port}"
    else
      "http://${service.domain}:${port}, http://${name}:${port}";
in
{
  lumine.network.caddy = {
    enable = true;
    backend = {
      enable = true;
      address = host.address;
      source = fleet.luminet.address;
      port = host.proxyPort;
    };
  };

  lumine.network.firewall.localOnlyTCPPorts = privatePorts;

  services.caddy.virtualHosts = lib.mapAttrs' (
    name: service:
    lib.nameValuePair (siteAddress name service) {
      extraConfig = ''
        reverse_proxy 127.0.0.1:${toString service.port}
      '';
    }
  ) proxyServices;
}
