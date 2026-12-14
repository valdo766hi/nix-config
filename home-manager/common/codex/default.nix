{
  lib,
  pkgs,
  ...
}: let
  python = pkgs.python3.withPackages (ps: [ps.tomlkit]);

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
  home.file.".codex/AGENTS.md".source = ../agent-instructions.md;

  home.activation.codexConfig = lib.hm.dag.entryAfter ["linkGeneration"] ''
    if [[ ! -v DRY_RUN ]]; then
      ${python}/bin/python - ${lib.escapeShellArg (builtins.toJSON codexConfig.mcp_servers)} <<'PYTHON'
    import json
    import sys
    from pathlib import Path
    from tempfile import NamedTemporaryFile

    import tomlkit

    path = Path.home() / ".codex/config.toml"
    original = path.read_text() if path.exists() else ""
    config = tomlkit.parse(original)
    servers = config.setdefault("mcp_servers", {})
    for name, settings in json.loads(sys.argv[1]).items():
        servers.setdefault(name, {}).update(settings)

    updated = tomlkit.dumps(config)
    if updated != original or path.is_symlink():
        with NamedTemporaryFile("w", dir=path.parent, delete=False) as tmp:
            tmp.write(updated)
        Path(tmp.name).replace(path)
    PYTHON
    fi
  '';
}
