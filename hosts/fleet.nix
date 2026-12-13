{ lib }:

let
  types = import ../modules/types { inherit lib; };
in
(lib.evalModules {
  modules = [
    { options.hosts = lib.mkOption { type = lib.types.attrsOf types.fleetHost; }; }
    {
      hosts = {
        luminet = {
          address = "10.67.0.1";
          services.headscale = {
            domain = "headscale.luuumine.com";
            port = 8080;
            public = true;
          };
        };
        wr3000h = {
          address = "10.67.0.10";
          macAddress = "d4:0d:ab:9c:e7:79";
        };
        luminix = {
          address = "10.67.0.172";
          macAddress = "10:ff:e0:e3:d2:d1";
        };
        pixel9a = {
          address = "10.67.0.160";
          macAddress = "f6:c8:d2:65:d5:c3";
        };
        luminadel = {
          address = "10.67.0.129";
          macAddress = "34:5a:60:5e:2a:2f";
          proxyPort = 8090;
          tcpForwards = {
            forgejo = 3146;
            monero = 18080;
            minecraft = 25565;
          };
          services = {
            ai = {
              domain = "ai.luuumine.com";
              port = 1338;
              public = true;
            };
            api = {
              domain = "api.luuumine.com";
              port = 3000;
              public = true;
            };
            cache = {
              domain = "cache.luuumine.com";
              port = 5000;
              public = true;
            };
            delhommais-com = {
              domain = "delhommais.com";
              public = true;
              proxyHandled = true;
            };
            flaresolverr = {
              domain = "flaresolverr.vpn.luuumine.com";
              port = 8191;
            };
            git = {
              domain = "git.luuumine.com";
              port = 3145;
              public = true;
            };
            gym = {
              domain = "gym.luuumine.com";
              port = 3030;
              public = true;
              proxyHandled = true;
            };
            jellyfin = {
              domain = "jellyfin.vpn.luuumine.com";
              port = 8096;
            };
            killer = {
              domain = "killer.luuumine.com";
              port = 4321;
              public = true;
            };
            luuumine-com = {
              domain = "luuumine.com";
              public = true;
              proxyHandled = true;
            };
            photos = {
              domain = "photos.delhommais.com";
              port = 2283;
              public = true;
              proxyHandled = true;
            };
            prowlarr = {
              domain = "prowlarr.vpn.luuumine.com";
              port = 9696;
            };
            radarr = {
              domain = "radarr.vpn.luuumine.com";
              port = 7878;
            };
            requests = {
              domain = "requests.vpn.luuumine.com";
              port = 5055;
            };
            sonarr = {
              domain = "sonarr.vpn.luuumine.com";
              port = 8989;
            };
            torrent = {
              domain = "torrent.vpn.luuumine.com";
              port = 8888;
            };
            vault = {
              domain = "vault.luuumine.com";
              port = 8222;
              public = true;
            };
            watch = {
              domain = "watch.luuumine.com";
              public = true;
            };
            wealthfolio = {
              domain = "wealthfolio.vpn.luuumine.com";
              port = 8088;
            };
          };
        };
      };
    }
  ];
}).config.hosts
