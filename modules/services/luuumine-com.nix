{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.lumine.services.luuumine-com;
  caddyCfg = config.lumine.network.caddy;
  site =
    if caddyCfg.backend.enable then
      "http://${cfg.domain}:${toString caddyCfg.backend.port}"
    else
      "https://${cfg.domain}";
in
{
  options.lumine.services.luuumine-com = {
    enable = lib.mkEnableOption "luuumine.com website hosting";
    domain = lib.mkOption {
      type = lib.types.str;
      default = "luuumine.com";
      description = "domain for the website";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = caddyCfg.enable;
        message = "caddy must be enabled to host luuumine.com";
      }
    ];

    services.caddy.virtualHosts.${site}.extraConfig = ''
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
