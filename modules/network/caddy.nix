{
  config,
  lib,
  pkgs,
  loginServer,
  secretsPath,
  ...
}:

let
  cfg = config.lumine.network.caddy;
  hostname = config.lumine.system.hostname;
  dataDir = toString config.services.caddy.dataDir;
  caddyPackage = pkgs.caddy.withPlugins {
    plugins = [
      # latest from https://github.com/caddy-dns/cloudflare/tags
      "github.com/caddy-dns/cloudflare@v0.2.4"
      # nix run nixpkgs\#go -- list -m github.com/tailscale/caddy-tailscale@main
      "github.com/tailscale/caddy-tailscale@v0.0.0-20261209051128-6aee672bb174"
    ];
    hash = "sha256-CkqPsxyzafrzRPXmR8XCUYxo/I6uTIUpeg6lw8Vh4vo=";
  };
in
{
  options.lumine.network.caddy = {
    enable = lib.mkEnableOption "caddy reverse proxy";
    public = lib.mkEnableOption "public https with cloudflare dns validation";
    backend = {
      enable = lib.mkEnableOption "source-restricted http backend";
      address = lib.mkOption { type = lib.types.str; };
      source = lib.mkOption { type = lib.types.str; };
      port = lib.mkOption { type = lib.types.port; };
    };
    private = {
      nodes = lib.mkOption {
        default = { };
        type = lib.types.attrsOf (
          lib.types.submodule {
            options = {
              domain = lib.mkOption { type = lib.types.str; };
              upstream = lib.mkOption { type = lib.types.str; };
            };
          }
        );
        description = "private service nodes and their http upstreams";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !(cfg.public && cfg.backend.enable);
        message = "Caddy cannot be both a public edge and a restricted backend.";
      }
      {
        assertion = cfg.private.nodes == { } || cfg.public;
        message = "Private Caddy nodes require the public Caddy configuration.";
      }
    ];

    networking.firewall.allowedTCPPorts = lib.mkIf cfg.public [
      80
      443
    ];

    lumine.network.firewall.restrictedIPv4TCPListeners = lib.mkIf cfg.backend.enable [
      {
        inherit (cfg.backend) address source port;
      }
    ];

    age.secrets.caddy_env = lib.mkIf cfg.public {
      file = secretsPath + "/${hostname}/caddy.age";
      owner = "caddy";
      group = "caddy";
    };

    services.caddy = {
      enable = true;
      environmentFile = lib.mkIf cfg.public config.age.secrets.caddy_env.path;
      package = if cfg.public then caddyPackage else pkgs.caddy;
      globalConfig = ''
        ${lib.optionalString cfg.public "acme_dns cloudflare {env.CLOUDFLARE_API_TOKEN}"}
        ${lib.optionalString (cfg.private.nodes != { }) ''
          tailscale {
            auth_key {env.TS_AUTHKEY}
            control_url https://${loginServer}
          }
        ''}
        ${lib.optionalString cfg.backend.enable ''
          auto_https off
          default_bind ${cfg.backend.address}
          servers {
            trusted_proxies static ${cfg.backend.source}/32
            trusted_proxies_strict
          }
        ''}
      '';
      virtualHosts = lib.mapAttrs' (name: node: {
        name = "http://${node.domain}, http://${name}";
        value.extraConfig = ''
          bind tailscale/${name}
          reverse_proxy ${node.upstream}
        '';
      }) cfg.private.nodes;
    };
    systemd.services.caddy = {
      after = lib.optional (cfg.private.nodes != { }) "headscale.service";
      environment = lib.mkIf (cfg.private.nodes != { }) {
        HOME = dataDir;
        XDG_CONFIG_HOME = "${dataDir}/.config";
      };
      serviceConfig = {
        RestartPreventExitStatus = lib.mkIf (cfg.backend.enable || cfg.private.nodes != { }) (
          lib.mkForce ""
        );
      };
    };
  };
}
