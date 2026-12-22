{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.lumine.services.delhommais-com;
  caddyCfg = config.lumine.network.caddy;
  site =
    if caddyCfg.backend.enable then
      "http://${cfg.domain}:${toString caddyCfg.backend.port}"
    else
      "https://${cfg.domain}";
in
{
  options.lumine.services.delhommais-com = {
    enable = lib.mkEnableOption "delhommais.com website hosting";
    domain = lib.mkOption {
      type = lib.types.str;
      default = "delhommais.com";
      description = "domain for the website";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = caddyCfg.enable;
        message = "caddy must be enabled to host delhommais.com";
      }
    ];

    services.caddy.virtualHosts.${site}.extraConfig = ''
      root * ${pkgs.lumine.delhommais-com}
      try_files {path} {path}/ {path}.html
      file_server

      handle_errors {
        redir https://${cfg.domain} temporary # 302
      }
    '';
  };
}
