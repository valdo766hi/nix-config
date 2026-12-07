{pkgs, ...}: let
  tomlFormat = pkgs.formats.toml {};

  codexConfig = {
    mcp_servers = {
      context7 = {
        url = "https://mcp.context7.com/mcp";
        bearer_token_env_var = "CONTEXT7_API_KEY";
      };

      exa = {
        url = "https://mcp.exa.ai/mcp";
      };
    };
  };
in {
  home.file = {
    ".codex/AGENTS.md".source = ../agent-instructions.md;
    ".codex/config.toml".source = tomlFormat.generate "codex-config.toml" codexConfig;
  };
}
