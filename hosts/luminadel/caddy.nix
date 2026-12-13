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
  proxyServices = lib.filterAttrs (name: service: service.port != null && name != "gym") services;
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

  services.caddy.virtualHosts =
    lib.mapAttrs' (
      name: service:
      lib.nameValuePair (siteAddress name service) {
        extraConfig = ''
          ${lib.optionalString (name == "photos") ''
            request_body {
              max_size 5000MB
            }
          ''}
          reverse_proxy 127.0.0.1:${toString service.port}
        '';
      }
    ) proxyServices
    // lib.optionalAttrs config.lumine.services.delhommais-com.enable {
      "http://${services.delhommais.domain}:${port}".extraConfig = ''
        root * ${pkgs.lumine.delhommais-com}
        try_files {path} {path}/ {path}.html
        file_server
        handle_errors {
          redir https://${services.delhommais.domain} temporary
        }
      '';
    }
    // lib.optionalAttrs config.lumine.services.luuumine-com.enable {
      "http://${services.luuumine.domain}:${port}".extraConfig = ''
        root * ${pkgs.lumine.luuumine-com}
        try_files {path} {path}/ {path}.html
        file_server
        handle_errors 404 {
          rewrite * /404.html
          file_server
        }
        handle_errors {
          respond "{err.status_code} {err.status_text}"
        }
      '';
    };
}
