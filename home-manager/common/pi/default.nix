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
      ''PI_OPENAI_SERVER_COMPACTION_RATIO="''${PI_OPENAI_SERVER_COMPACTION_RATIO:-}"''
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
in {
  imports = [./subagent];

  home.packages = [skillSecCheck piTmpRm];

  home.file = {
    ".pi/agent/extensions/rtk.ts".source = ./extensions/rtk/rtk.ts;
    ".pi/agent/extensions/token-speed.ts".source = ./extensions/token-speed.ts;
    ".pi/agent/extensions/pi-permission-system/config.json" = {
      source = ./extensions/pi-permission-system/config.json;
      force = true;
    };
    ".pi/agent/openai-server-compaction.json".text = builtins.toJSON {
      thresholdRatio = 1.0;
    };
    ".pi/agent/plannotator.json".source = ./extensions/plannotator/config.json;
    ".pi/agent/pi-fff.json".text = builtins.toJSON {mode = "override";};
    ".pi/agent/lazy-skill.json".text = builtins.toJSON {
      routing = "adaptive";
    };
    ".local/bin/pi-package-security-check" = {
      source = ./scripts/pi-package-security-check;
      executable = true;
    };
    ".local/bin/pi-package-update" = {
      source = ./scripts/pi-package-update;
      executable = true;
    };
    ".pi/agent/themes/catppuccin-mocha.json".source = ./themes/catppuccin-mocha.json;
    ".pi/agent/APPEND_SYSTEM.md".source = ../agent-instructions.md;
  };

  # Trial of Pi's built-in MCP; restore pi-mcp-adapter by re-enabling its
  # package pin, -builtin:mcp, and ~/.config/mcp/mcp.json with these servers.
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
      tuiMode = "fullscreen";
      fullscreenExitOutput = "resume-hint";
      defaultProvider = "openai-codex";
      defaultModel = "gpt-6.2-sol";
      hideThinkingBlock = true;
      defaultThinkingLevel = "high";
      defaultTools = ["+codemode"];
      compaction.enabled = true;
      packages = [
        "npm:pi-lens@4.5.3"
        # npm:pi-mcp-adapter@5.0.0 (unquoted so pi-package-update skips it)
        "git:github.com/algal/pi-openai-server-compaction@8a3de2f3b0c178fdd6f73f2f94172dfc3943e466"
        "git:github.com/dmmulroy/pi-claude-cli@5597d6d705d95c5791dd97c939309e625094a4de"
        "npm:@plannotator/pi-extension@0.29.8"
        "npm:pi-subagents@0.90.0"
        # The published YOLO overlay requires permission-system <40.
        "npm:@gotgenes/pi-permission-system@39.1.2"
        "npm:@valdo766hi/pi-fast@0.1.5"
        "npm:@valdo766hi/pi-footer@0.3.0"
        "npm:@valdo766hi/pi-yolo@0.1.9"
        "npm:@valdo766hi/pi-lazy-skill-tool@0.3.1"
        "npm:@mtrojnar/pi-usage@0.2.1"
        "npm:@ff-labs/pi-fff@0.11.0"
      ];
    };
  };
}
