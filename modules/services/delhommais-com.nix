{
  config,
  lib,
  ...
}:
let
  cfg = config.lumine.services.delhommais-com;
  caddyCfg = config.lumine.network.caddy;
in
{
  options.lumine.services.delhommais-com = {
    enable = lib.mkEnableOption "delhommais.com website hosting";
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = caddyCfg.enable;
        message = "caddy must be enabled to host delhommais.com";
      }
    ];
  };
}
