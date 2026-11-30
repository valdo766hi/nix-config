{...}: {
  imports = [
    ./claude-code/default.nix
    ./cli.nix
    ./codex/default.nix
    ./dotfiles.nix
    ./git.nix
    ./herdr.nix
    ./lazygit.nix
    ./nix-tools.nix
    ./nushell.nix
    ./nvf/default.nix
    ./opencode/default.nix
    ./packages.nix
    ./palette.nix
    ./pi/default.nix
    ./pig/default.nix
    ./shell.nix
    ./starship.nix
    ./terminals.nix
    ./yazi/default.nix
  ];

  home.file.".gemini/GEMINI.md".source = ./agent-instructions.md;
}
