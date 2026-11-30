{
  configuredApps,
  pkgs,
  home,
}: let
  inherit (pkgs) lib;
  cfg = home.config;
  files = cfg.home.file;
in
  configuredApps.mkPi {
    inherit (cfg.programs.pi-coding-agent) package settings;
    agentFiles =
      (lib.mapAttrs' (
        name: file:
          lib.nameValuePair (lib.removePrefix ".pi/agent/" name) file.source
      ) (lib.filterAttrs (name: _: lib.hasPrefix ".pi/agent/" name) files))
      // {
        "extensions/pi-permission-system/config.json" =
          pkgs.writeText "pi-portable-permissions.json"
          (lib.replaceStrings ["~/.pi/agent"] ["~/.pi/nix-config/agent"]
            (builtins.readFile files.".pi/agent/extensions/pi-permission-system/config.json".source));
      };
    compactionRatio = (builtins.fromJSON files.".pi/agent/openai-server-compaction.json".text).thresholdRatio;
    runtimeInputs =
      [pkgs.local.rtk]
      ++ builtins.filter (package: builtins.elem (lib.getName package) ["skill-sec-check.sh" "pi-tmp-rm"]) cfg.home.packages
      ++ [pkgs.local.plannotator];
  }
