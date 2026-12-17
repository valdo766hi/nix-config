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
      ${python}/bin/python -I - ${lib.escapeShellArg (builtins.toJSON codexConfig.mcp_servers)} <<'PYTHON'
    from collections.abc import MutableMapping
    import json
    import sys
    from pathlib import Path
    from tempfile import NamedTemporaryFile

    import tomlkit
    from tomlkit.exceptions import TOMLKitError

    path = Path.home() / ".codex/config.toml"
    original = path.read_text() if path.exists() else ""
    try:
        config = tomlkit.parse(original)
    except TOMLKitError:
        print(f"warning: skipping invalid Codex config: {path}", file=sys.stderr)
        sys.exit(0)

    servers = config.get("mcp_servers")
    if servers is None:
        servers = tomlkit.table()
        config["mcp_servers"] = servers
    elif not isinstance(servers, MutableMapping):
        print(f"warning: skipping Codex config with non-table mcp_servers: {path}", file=sys.stderr)
        sys.exit(0)

    for name, settings in json.loads(sys.argv[1]).items():
        entry = servers.get(name)
        if entry is None:
            entry = tomlkit.table()
            servers[name] = entry
        elif not isinstance(entry, MutableMapping):
            print(f"warning: skipping Codex config with non-table mcp_servers.{name}: {path}", file=sys.stderr)
            sys.exit(0)
        entry.update(settings)

    updated = tomlkit.dumps(config)
    if updated != original or path.is_symlink():
        path.parent.mkdir(parents=True, exist_ok=True)
        tmp_path = None
        try:
            with NamedTemporaryFile("w", dir=path.parent, delete=False) as tmp:
                tmp_path = Path(tmp.name)
                tmp.write(updated)
            tmp_path.replace(path)
        except BaseException:
            if tmp_path is not None:
                tmp_path.unlink(missing_ok=True)
            raise
    PYTHON
    fi
  '';
}
