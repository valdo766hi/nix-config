{
  inputs,
  pkgs,
  ...
}: let
  piPackage = inputs.pi.packages.${pkgs.stdenv.hostPlatform.system}.pi;
  configuredApps = import ../../../pkgs/configured-apps {
    inherit pkgs;
    inherit (pkgs) lib;
  };

  piLauncher = configuredApps.mkCleanEnvWrapper {
    name = "pi";
    package = piPackage;
    extraEnv = [
      ''USER="''${USER:-$(id -un)}"''
      ''PI_CODING_AGENT_DIR="''${PI_CODING_AGENT_DIR:-$HOME/.pi/agent}"''
      "TMPDIR=/tmp"
      ''SSH_AUTH_SOCK="''${SSH_AUTH_SOCK:-}"''
      ''TYPESAFE_API_KEY="''${TYPESAFE_API_KEY:-}"''
      "PI_SKIP_VERSION_CHECK=1"
    ];
  };

  skillSecCheck = pkgs.writeShellApplication {
    name = "skill-sec-check.sh";
    runtimeInputs = with pkgs; [
      coreutils
      findutils
      jq
      trivy
    ];
    text = builtins.readFile ./scripts/skill-sec-check.sh;
  };
  piTmpRm = pkgs.writeShellApplication {
    name = "pi-tmp-rm";
    text = ''
      exec ${pkgs.python3}/bin/python3 -I ${./scripts/pi-tmp-rm.py} "$@"
    '';
  };
  piPackageSecurityCheck = pkgs.writeShellApplication {
    name = "pi-package-security-check";
    runtimeInputs = with pkgs; [
      coreutils
      nodejs
    ];
    text = builtins.readFile ./scripts/pi-package-security-check;
  };
  piPackageUpdate = pkgs.writeShellApplication {
    name = "pi-package-update";
    runtimeInputs = with pkgs; [
      coreutils
      git
      nodejs
      piPackageSecurityCheck
    ];
    text = builtins.readFile ./scripts/pi-package-update;
  };
in {
  imports = [./subagent];

  home.packages = [
    skillSecCheck
    piTmpRm
    piPackageSecurityCheck
    piPackageUpdate
  ];

  home.file = {
    ".pi/agent/extensions/rtk.ts".source = ./extensions/rtk/rtk.ts;
    ".pi/agent/extensions/token-speed.ts".source = ./extensions/token-speed.ts;
    ".pi/agent/extensions/pi-permission-system/config.json" = {
      source = ./extensions/pi-permission-system/config.json;
      force = true;
    };
    ".pi/agent/plannotator.json".source = ./extensions/plannotator/config.json;
    ".pi/agent/pi-fff.json".text = builtins.toJSON {mode = "override";};
    ".pi/agent/themes/catppuccin-mocha.json".source = ./themes/catppuccin-mocha.json;
    ".pi/agent/APPEND_SYSTEM.md".source = ../agent-instructions.md;
  };

  home.file.".pi/agent/mcp.json".text = builtins.toJSON {
    mcpServers = {
      context7 = {
        url = "https://mcp.context7.com/mcp";
        headers.Authorization = "Bearer \${CONTEXT7_API_KEY}";
        description = "Current library and framework documentation";
      };

      exa = {
        url = "https://mcp.exa.ai/mcp";
        headers."x-api-key" = "\${EXA_API_KEY}";
        description = "Web search and page content";
      };
    };
  };

  programs.pi-coding-agent = {
    enable = true;
    package = piLauncher;

    settings = {
      theme = "catppuccin-mocha";
      quietStartup = "header";
      tuiMode = "fullscreen";
      fullscreenExitOutput = "resume-hint";
      defaultProvider = "openai-codex";
      defaultModel = "gpt-6.2-sol";
      transport = "sse";
      hideThinkingBlock = true;
      defaultThinkingLevel = "high";
      defaultTools = ["+codemode"];
      compaction.enabled = true;
      notices = {
        cacheMisses = true;
        compactionCosts = true;
        reasoningDrops = true;
      };
      terminal.showTerminalProgress = true;
      packages = [
        "npm:pi-lens@4.6.0"
        "git:github.com/dmmulroy/pi-claude-cli@04f4c184957811a775baaed266fdd48974439e28"
        "npm:@plannotator/pi-extension@0.29.24"
        "npm:pi-subagents@0.90.0"
        "npm:@gotgenes/pi-permission-system@46.1.1"
        "npm:@valdo766hi/pi-fast@0.1.6"
        "npm:@valdo766hi/pi-footer@0.3.1"
        "npm:@valdo766hi/pi-yolo@0.2.0"
        "npm:@mtrojnar/pi-usage@0.2.1"
        "npm:@ff-labs/pi-fff@0.11.0"
      ];
    };
  };
}
