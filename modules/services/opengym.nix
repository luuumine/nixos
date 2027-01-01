{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.lumine.services.opengym;
  caddyCfg = config.lumine.network.caddy;
  site =
    if caddyCfg.backend.enable then
      "http://${cfg.domain}:${toString caddyCfg.backend.port}"
    else
      "https://${cfg.domain}";
in
{
  options.lumine.services.opengym = {
    enable = lib.mkEnableOption "opengym workout tracker";

    domain = lib.mkOption {
      type = lib.types.str;
      default = "gym.luuumine.com";
      description = "public domain for the opengym instance";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 3030;
      description = "internal port for the opengym api";
    };

    inviteOnly = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "whether new profiles require an invite code";
    };

    allowGuest = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "whether to allow continue without account";
    };

    adminUids = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "list of admin user ids";
    };

    coach = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "whether to enable the ai coach";
      };
      jobTimeoutSeconds = lib.mkOption {
        type = lib.types.nullOr lib.types.ints.unsigned;
        default = null;
        description = "raise the job budget for slow local ai models";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion =
          !(lib.hasInfix "://" cfg.domain)
          && !(lib.hasInfix "/" cfg.domain)
          && !(lib.hasInfix ":" cfg.domain);
        message = "lumine.services.opengym.domain must be a bare hostname without scheme, port, or path.";
      }
      {
        assertion =
          !caddyCfg.enable
          || (
            config.services.opengym.basePath == "/" && config.services.opengym.exerciseMediaPackage != null
          );
        message = "The openGym Caddy route requires the root path and an exercise media package.";
      }
    ];

    services.opengym = {
      enable = true;
      package = pkgs.lumine.opengym;
      exerciseMediaPackage = pkgs.lumine.opengym.media;

      inherit (cfg)
        port
        inviteOnly
        allowGuest
        adminUids
        ;

      coachDisabled = !cfg.coach.enable;
      coachJobTimeoutSeconds = cfg.coach.jobTimeoutSeconds;

      rpId = cfg.domain;
      origin = "https://${cfg.domain}";

      trustProxy = caddyCfg.enable;
    };

    services.caddy.virtualHosts.${site}.extraConfig = lib.mkIf caddyCfg.enable ''
      handle /api/* {
        reverse_proxy localhost:${toString cfg.port} {
          header_up X-Forwarded-For {client_ip}
        }
      }
      handle_path /exercise-media/* {
        root * ${config.services.opengym.exerciseMediaPackage}
        file_server
      }
      handle {
        root * ${config.services.opengym.package.passthru.frontend}
        try_files {path} /index.html
        file_server
      }
    '';
  };
}
