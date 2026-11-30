{pkgs, ...}: {
  home.packages = [
    pkgs.local.helix-mono
    pkgs.maple-mono.truetype
  ];
}
