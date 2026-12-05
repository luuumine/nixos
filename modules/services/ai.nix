{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.lumine.services.ai;
  caddyCfg = config.lumine.network.caddy;
  types = import ../types { inherit lib; };
in
{
  options.lumine.services.ai = {
    enable = lib.mkEnableOption "llama.cpp ai server";

    port = lib.mkOption {
      type = lib.types.port;
      default = 1337;
      description = "port for the llama-server api";
    };

    webuiPort = lib.mkOption {
      type = lib.types.port;
      default = 8080;
      description = "port for open-webui";
    };

    model = lib.mkOption {
      type = lib.types.either lib.types.path lib.types.str;
      description = "path to the gguf model (or first shard if split)";
    };

    mmproj = lib.mkOption {
      type = lib.types.nullOr (lib.types.either lib.types.path lib.types.str);
      default = null;
      description = "optional multimodal projector gguf path";
    };

    gpu = lib.mkOption {
      type = lib.types.nullOr types.gpu;
      default = null;
      description = "gpu to use for acceleration";
    };

    contextSize = lib.mkOption {
      type = lib.types.int;
      default = 0;
      description = "kv cache context size in tokens (0 = loaded from model)";
    };

    parallelSessions = lib.mkOption {
      type = lib.types.int;
      default = -1;
      description = "number of parallel sessions (-1 = auto)";
    };

    gpuLayers = lib.mkOption {
      type = lib.types.either lib.types.int (
        lib.types.enum [
          "auto"
          "all"
        ]
      );
      default = "auto";
      example = "all";
      description = "number of layers to offload to gpu ('auto', 'all', or integer)";
    };

    cpuMoeLayers = lib.mkOption {
      type = lib.types.nullOr lib.types.int;
      default = null;
      description = "number of MoE layers to keep on CPU (--n-cpu-moe)";
    };

    overrideTensor = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "tensor offload overrides (-ot)";
    };

    extraSettings = lib.mkOption {
      type = lib.types.attrsOf lib.types.anything;
      default = { };
      description = "additional key-value flags passed to services.llama-cpp.settings";
    };

    extraFlags = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "additional raw CLI flags for llama-server";
    };
  };

  config = lib.mkIf cfg.enable {
    services.llama-cpp = {
      enable = true;

      package =
        if cfg.gpu != null && cfg.gpu.brand == "nvidia" then
          pkgs.llama-cpp.override { cudaSupport = true; }
        else if cfg.gpu != null && cfg.gpu.brand == "amd" then
          pkgs.llama-cpp.override { rocmSupport = true; }
        else
          pkgs.llama-cpp;

      extraFlags =
        cfg.extraFlags
        ++ lib.optionals (cfg.mmproj != null) [
          "--mmproj"
          (toString cfg.mmproj)
          "--no-mmproj-offload"
        ];

      settings = {
        host = "127.0.0.1";
        inherit (cfg) port model;
        ctx-size = cfg.contextSize;
        parallel = cfg.parallelSessions;
        n-gpu-layers = cfg.gpuLayers;
      }
      // lib.optionalAttrs (cfg.cpuMoeLayers != null) {
        n-cpu-moe = cfg.cpuMoeLayers;
      }
      // lib.optionalAttrs (cfg.overrideTensor != null) {
        ot = cfg.overrideTensor;
      }
      // cfg.extraSettings;
    };

    systemd.services.llama-cpp.environment = lib.mkIf (cfg.gpu != null && cfg.gpu.brand == "nvidia") {
      CUDA_VISIBLE_DEVICES = "0";
    };

    services.open-webui = {
      enable = true;
      host = "127.0.0.1";
      port = cfg.webuiPort;
      environment = {
        OPENAI_API_BASE_URL = "http://127.0.0.1:${toString cfg.port}/v1";
        OPENAI_API_KEY = "sk-local";
        ENABLE_OLLAMA_API = "false";
        ENABLE_SIGNUP = "true";
        DEFAULT_USER_ROLE = "pending";
        ENABLE_WEB_SEARCH = "false";
        ENABLE_COMMUNITY_SHARING = "false";
        OFFLINE_MODE = "true";
      };
    };

    services.caddy = lib.mkIf caddyCfg.enable {
      virtualHosts."http://ai.vpn.luuumine.com, http://ai" = {
        extraConfig = ''
          bind tailscale/ai
          reverse_proxy 127.0.0.1:${toString cfg.webuiPort}
        '';
      };
    };
  };
}
