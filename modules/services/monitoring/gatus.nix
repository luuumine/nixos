{
  config,
  lib,
  ...
}:

let
  cfg = config.lumine.services.gatus;
  fleet = import ../../../hosts/fleet.nix { inherit lib; };

  services = lib.sort (a: b: a.name < b.name) (
    lib.concatLists (
      lib.mapAttrsToList (
        _: host:
        lib.mapAttrsToList (serviceName: service: {
          name = serviceName;
          group = if service.public then "External" else "Internal";
          url = "${if service.public then "https" else "http"}://${service.domain}";
          public = service.public or false;
        }) host.services
      ) fleet
    )
  );

  serviceEndpoints = map (service: {
    inherit (service) name group url;
    interval = "1m";
    conditions = [ "[STATUS] < 400" ] ++ lib.optional service.public "[CERTIFICATE_EXPIRATION] > 168h";
  }) services;

  pingEndpoints = map (target: {
    name = builtins.head (lib.splitString "." target);
    group = "Infra";
    url = "icmp://${target}";
    interval = "1m";
    conditions = [ "[CONNECTED] == true" ];
  }) cfg.pingTargets;
in
{
  options.lumine.services.gatus = {
    enable = lib.mkEnableOption "gatus status page";

    domain = lib.mkOption {
      type = lib.types.str;
      default = "status.luuumine.com";
      description = "public domain for the status page";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 8081;
      description = "port for the gatus web interface";
    };

    pingTargets = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [ "luminet.vpn.luuumine.com" ];
      description = "hostnames to check with ICMP ping";
    };
  };

  config = lib.mkIf cfg.enable {
    services.gatus = {
      enable = true;

      settings = {
        metrics = true;

        web = {
          address = "127.0.0.1";
          inherit (cfg) port;
        };

        storage = {
          type = "sqlite";
          path = "/var/lib/gatus/gatus.db";
        };

        ui = {
          title = "Lumine Status";
          description = "Real-time status of external and internal services";
          header = "Lumine Status";
          "dashboard-heading" = "Services & Infra";
          "default-sort-by" = "group";
          "dark-mode" = true;
        };

        endpoints = serviceEndpoints ++ pingEndpoints;
      };
    };
  };
}
