{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.lumine.services.immich;
  caddyCfg = config.lumine.network.caddy;
  userName = config.lumine.user.name;
  types = import ../types { inherit lib; };
  site =
    if caddyCfg.backend.enable then
      "http://${cfg.domain}:${toString caddyCfg.backend.port}"
    else
      "https://${cfg.domain}";
in
{
  options.lumine.services.immich = {
    enable = lib.mkEnableOption "immich photo server";
    domain = lib.mkOption {
      type = lib.types.str;
      default = "photos.delhommais.com";
      description = "domain for the website";
    };
    port = lib.mkOption {
      type = lib.types.port;
      default = 2283;
      description = "immich internal port";
    };
    gpu = lib.mkOption {
      type = lib.types.nullOr types.gpu;
      default = null;
      description = "gpu submodule for machine learning and transcoding";
    };
  };

  config = lib.mkIf cfg.enable {
    hardware.graphics = lib.mkIf (cfg.gpu != null) {
      enable = true;
      extraPackages = lib.mkIf (cfg.gpu.brand == "intel") [
        pkgs.intel-media-driver
        pkgs.intel-vaapi-driver
      ];
    };

    services.immich = {
      enable = true;
      inherit (cfg) port;
      host = "127.0.0.1";
      openFirewall = false;
      machine-learning.enable = cfg.gpu != null;
      accelerationDevices = lib.mkIf (cfg.gpu != null && cfg.gpu.path != null) [ cfg.gpu.path ];
    };

    users.groups.immich.members = [ userName ];
    users.users.immich.extraGroups = [
      "video"
      "render"
    ];

    systemd.tmpfiles.settings.immich = {
      "/var/lib/immich".e.mode = lib.mkForce "0750";
    };

    services.caddy.virtualHosts = lib.mkIf caddyCfg.enable {
      ${site}.extraConfig = ''
        request_body {
          max_size 5000MB
        }
        reverse_proxy 127.0.0.1:${toString cfg.port}
      '';
    };
  };
}
