{
  config,
  lib,
  ...
}:

let
  cfg = config.lumine.services.automation;
  userName = config.lumine.user.name;
in
{
  options.lumine.services.automation = {
    enable = lib.mkEnableOption "media automation";
    ports = {
      sonarr = lib.mkOption {
        type = lib.types.port;
        default = 8989;
        description = "sonarr web interface port";
      };
      radarr = lib.mkOption {
        type = lib.types.port;
        default = 7878;
        description = "radarr web interface port";
      };
      prowlarr = lib.mkOption {
        type = lib.types.port;
        default = 9696;
        description = "prowlarr web interface port";
      };
      flaresolverr = lib.mkOption {
        type = lib.types.port;
        default = 8191;
        description = "flaresolverr api port";
      };
      requests = lib.mkOption {
        type = lib.types.port;
        default = 5055;
        description = "seerr web interface port";
      };
      torrent = lib.mkOption {
        type = lib.types.port;
        default = 8888;
        description = "qbittorrent web interface port";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    users.users.media = {
      isSystemUser = true;
      group = "media";
    };

    services.sonarr = {
      enable = true;
      user = "media";
      group = "media";
      settings.server.port = cfg.ports.sonarr;
    };
    services.radarr = {
      enable = true;
      user = "media";
      group = "media";
      settings.server.port = cfg.ports.radarr;
    };
    services.prowlarr = {
      enable = true;
      settings.server.port = cfg.ports.prowlarr;
    };
    services.flaresolverr = {
      enable = true;
      port = cfg.ports.flaresolverr;
    };

    services.seerr = {
      enable = true;
      port = cfg.ports.requests;
    };

    services.qbittorrent = {
      enable = true;
      user = "media";
      group = "media";
      webuiPort = cfg.ports.torrent;
    };

    users.groups.media.members = [
      userName
      "media"
    ];
  };
}
