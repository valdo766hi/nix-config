# Repo-owned packages live under `local` so they never shadow nixpkgs names:
# nixpkgs has its own `rtk`.
{inputs}: final: _prev: {
  local = {
    helix-mono = final.callPackage ../pkgs/helix-mono {};
    leaf = final.callPackage ../pkgs/leaf {};
    plannotator = final.callPackage ../pkgs/plannotator {};
    rtk = final.callPackage ../pkgs/rtk {};
  };
  llm-agents = inputs.llm-agents.packages.${final.stdenv.hostPlatform.system};
}
