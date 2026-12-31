{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.lumine.shell;
  userName = config.lumine.user.name;
in
{
  options.lumine.shell.enable = lib.mkEnableOption "shell";

  config = lib.mkIf cfg.enable {
    users.defaultUserShell = pkgs.bashInteractive;

    home-manager.users.${userName} =
      { config, ... }:
      {
        programs.btop.enable = true;
        programs.fzf = {
          enable = true;
          enableBashIntegration = true;
        };

        programs.eza = {
          enable = true;
          git = true;
          extraOptions = [
            "--group-directories-first"
            "--header"
          ];
        };

        programs.bash = {
          enable = true;

          # History settings
          historySize = 10000;
          historyFile = "${config.xdg.dataHome}/bash/history";
          historyControl = [
            "ignoredups"
            "ignorespace"
            "erasedups"
          ];

          # Aliases
          shellAliases = {
            # Default eza overrides
            ls = "eza";
            la = "eza -a";
            ll = "eza -l";
            lla = "eza -la";

            lt = "eza --tree";
            llt = "eza -l --tree";
            ltg = "eza -a --tree --git-ignore";

            # Nix develop
            nd = "nix develop";
          };

          initExtra = ''
            bind '"\e[1;5C": forward-word'
            bind '"\e[1;5D": backward-word'
            bind '"\C-h": backward-kill-word'
          '';
        };

        programs.direnv = {
          enable = true;
          nix-direnv.enable = true;
          enableBashIntegration = true;
          silent = true;
        };
      };
  };
}
