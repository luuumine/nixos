{
  config,
  lib,
  pkgs,
  loginServer,
  vpnDomain,
  secretsPath,
  ...
}:

let
  cfg = config.lumine.network.caddy;

  tsCfg = config.lumine.network.tailscale;
  hsCfg = config.lumine.network.headscale;

  hostname = config.lumine.system.hostname;
in
{
  options.lumine.network.caddy = {
    enable = lib.mkEnableOption "caddy reverse proxy";
  };

  config = lib.mkIf cfg.enable {
    networking.firewall.allowedTCPPorts = [
      80
      443
    ];

    age.secrets.caddy_env = {
      file = secretsPath + "/${hostname}/caddy.age";
      owner = "caddy";
      group = "caddy";
    };

    services.caddy = {
      enable = true;
      environmentFile = config.age.secrets.caddy_env.path;

      package = pkgs.caddy.withPlugins {
        plugins = [
          # latest from https://github.com/caddy-dns/cloudflare/tags
          "github.com/caddy-dns/cloudflare@v0.2.4"
          # nix run nixpkgs\#go -- list -m github.com/tailscale/caddy-tailscale@main
          "github.com/tailscale/caddy-tailscale@v0.0.0-20261209051128-6aee672bb174"
        ];
        hash = "sha256-CkqPsxyzafrzRPXmR8XCUYxo/I6uTIUpeg6lw8Vh4vo=";
      };

      globalConfig = ''
        acme_dns cloudflare {env.CLOUDFLARE_API_TOKEN}

        tailscale {
          auth_key {env.TS_AUTHKEY}
          control_url {env.TS_BASE_URL}
        }
      '';
    };

    systemd.services.caddy = {
      after =
        lib.optional tsCfg.enable "tailscaled.service" ++ lib.optional hsCfg.enable "headscale.service";

      environment = {
        TS_BASE_URL = "https://headscale.luuumine.com";
      };
    };

    services.caddy.virtualHosts = {
      ${loginServer}.extraConfig = ''
        reverse_proxy 100.64.0.23:8080
      '';
      # "http://plane.${vpnDomain}, http://plane" = {
      #   extraConfig = ''
      #     bind tailscale/plane
      #     reverse_proxy 100.64.0.23:8081
      #   '';
      # };
    };

  };
}
