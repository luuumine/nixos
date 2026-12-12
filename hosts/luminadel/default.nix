{ config, ... }:

let
  gpus = config.lumine.system.gpus;
in
{
  imports = [
    ./hardware.nix
    ./filesystem.nix
    ./backups.nix
  ];

  users.users.lumine.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOSF50b9uHqWXQgWC7T5dg2VMBYqI4T4I6VnEkm2R5aX"
  ];

  lumine = {
    initrd-ssh = {
      enable = true;
      port = 49152;
      networkDrivers = [ "r8169" ];
    };

    user.name = "lumine";
    system = {
      enable = true;
      hostname = "luminadel";
      gpus = {
        intel-igpu = {
          brand = "intel";
          path = "/dev/dri/by-path/pci-0000:00:02.0-render";
        };
        rtx3060 = {
          brand = "nvidia";
          path = "/dev/dri/by-path/pci-0000:7b:00.0-render";
        };
      };
    };

    nix.enable = true;

    apps.enable = true;

    network = {
      ssh.enable = true;
      caddy.enable = true;
      headscale = {
        enable = true;
        port = 8080;
        headplane = {
          enable = true;
          port = 8081;
        };
      };
      tailscale = {
        enable = true;
        exitNode = true;
      };
      mullvad = {
        enable = true;
        address = "10.74.249.190/32";
        exitNode = {
          publicKey = "hnRyse6QxPPcZOoSwRsHUtK1W+APWXnIoaDTmH6JsHQ=";
          endpoint = "193.32.249.69:51820";
        };
      };
    };

    services = {
      api.enable = true;

      harmonia.enable = true;

      monero = {
        node = {
          enable = true;
          rpc.address = "0.0.0.0";
        };
        xmrig = {
          enable = true;
          address = "886zJ61dBjPKTvYAqUNn8U2LZsMWHCbE6BT4mUcVAMMLKfntZCzgvAy3jdTiBdWuw4KRPP1UG3gz5Wj7UwSvHHNaRnMCsmp";
          threads = 6;
          pools = [
            "pool.hashvault.pro:443"
            "pool.hashvault.sh:443"
            "pool.supportxmr.com:3333"
          ];
        };
      };

      delhommais-com.enable = true;
      luuumine-com.enable = true;

      minecraft = {
        enable = true;
        serverProperties = {
          difficulty = "hard";
          "level-seed" = "19104373647";
          "max-players" = 428;
          "view-distance" = 16;
          "simulation-distance" = 16;
          "white-list" = true;
          "enforce-whitelist" = true;
          "spawn-protection" = 0;
        };
        whitelist = {
          lumine = "076119e3-c0cf-48fb-8d1f-0a637f5f44ac";
          nicolosse = "b4076293-674a-4060-8e25-82ae310104b0";
        };
      };

      jellyfin = {
        enable = true;
        gpu = gpus.intel-igpu;
      };
      automation.enable = true;
      immich = {
        enable = true;
        gpu = gpus.intel-igpu;
      };
      git = {
        enable = true;
        runners = true;
      };
      vaultwarden.enable = true;
      wealthfolio.enable = true;

      ai = {
        enable = true;
        gpu = gpus.rtx3060;
        model = "/models/unsloth/Qwen4-35B-A3B/Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf";
        mmproj = "/models/unsloth/Qwen4-35B-A3B/mmproj-F16.gguf";
        contextSize = 131072;
        parallelSessions = 2;
        gpuLayers = "all";
        cpuMoeLayers = 25;
        overrideTensor = "per_layer_token_embd=CPU,blk.25.ffn_(up|down)_exps.weight=CPU";
        extraSettings = {
          jinja = true;
          load-mode = "mmap";
          lazy-mode = "on";
          cache-ram = 2048;
          flash-attn = "on";
          cache-type-k = "q4_0";
          cache-type-v = "q4_0";
          batch-size = 2048;
          ubatch-size = 1024;
          temp = 1.0;
          top-p = 0.95;
          top-k = 20;
          min-p = 0.0;
          presence-penalty = 0.0;
          repeat-penalty = 1.0;
          reasoning = "on";
        };
      };

      killer-game = {
        enable = true;
        language = "fr";
      };

      opengym = {
        enable = true;
        coach.enable = false;
        adminUids = [ "ncu_COkUqUmHzNje" ];
      };
    };

    shell.enable = true;
    starship = {
      enable = true;
      theme = {
        username = "bold #C77DFF";
        symbol = "bold #E3B505";
        hostname = "bold #C77DFF";
        directory = "bold yellow";
      };
    };
    git.enable = true;
    nvim.enable = true;
  };

}
