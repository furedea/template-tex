{
  description = "";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";
    treefmt-config = {
      url = "github:furedea/treefmt-config/v0.1.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      treefmt-config,
    }:
    let
      inherit (nixpkgs) lib;
      # x86_64-linux is where the reusable nix-check workflow builds the checks.
      systems = [
        "aarch64-darwin"
        "x86_64-linux"
      ];
      forAllSystems = f: lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
      treefmtFor =
        pkgs:
        pkgs.treefmt.withConfig [
          treefmt-config.modules.base
          treefmt-config.modules.docs
          treefmt-config.modules.tex
        ];
    in
    {
      formatter = forAllSystems treefmtFor;

      checks = forAllSystems (pkgs: {
        formatting = (treefmtFor pkgs).check self;
      });

      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          packages = [
            (treefmtFor pkgs)
            pkgs.commitlint
            pkgs.prek
            pkgs.texliveFull
          ];
          # --overwrite replaces earlier lefthook shims instead of keeping them as `.legacy` hooks.
          # An agent sandbox cannot write the prek cache or the hooks directory; the shell must
          # still start there, including under `set -e` loaders such as direnv.
          shellHook = ''
            prek install --overwrite --quiet || echo "prek install failed; run it outside the sandbox" >&2
          '';
        };
      });
    };
}
