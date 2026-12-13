{
  config,
  lib,
  ...
}:
let
  cfg = config.lumine.services.luuumine-com;
  caddyCfg = config.lumine.network.caddy;
in
{
  options.lumine.services.luuumine-com = {
    enable = lib.mkEnableOption "luuumine.com website hosting";
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = caddyCfg.enable;
        message = "caddy must be enabled to host luuumine.com";
      }
    ];
  };
}
