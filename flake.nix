# dev flake
# Development environment: Neovim via nvf (./nvf.nix; the old nixvim +
# LazyVim setup was removed after the migration — see MIGRATION-NVF.md and
# the parity comments in nvf.nix for how the two differ), Go and python
# toolchains, git, bootdev-cli, and more.
# Exposed as a home-manager module.
# TODO: Add picture support for Markdown
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # nvf — the Neovim distribution this flake builds (previously selectable
    # over nixvim via devtools.editor; nixvim is gone now).
    # Keeps its own locked nixpkgs (deliberate: nvf tests plugins against
    # the revision it ships; see migration review notes).
    nvf.url = "github:NotAShelf/nvf";

    # Plugins for the nvf config that are in neither nixpkgs nor nvf's pins.
    datastar-nvim = {
      url = "github:WillEhrendreich/datastar.nvim";
      flake = false;
    };
    everforest-nvim = {
      url = "github:neanias/everforest-nvim";
      flake = false;
    };
    flexoki-neovim = {
      url = "github:kepano/flexoki-neovim";
      flake = false;
    };
    matteblack-nvim = {
      url = "github:tahayvr/matteblack.nvim";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nvf,
      datastar-nvim,
      everforest-nvim,
      flexoki-neovim,
      matteblack-nvim,
      ...
    }:
    {
      # NixOS module — system-level dev tooling
      nixosModules.default =
        {
          config,
          lib,
          pkgs,
          ...
        }:
        {
          # Docker for dev workflows (also consumed by the Brother scanner flake)
          virtualisation.docker.enable = true;
        };

      # Home Manager module — editor, language servers, CLI tools
      homeManagerModules.dev =
        { pkgs, lib, ... }:
        {
          imports = [
            nvf.homeModules.nvf
          ];

          config = {
            programs.direnv = {
              enable = true;
              enableBashIntegration = true;
              nix-direnv.enable = true;
            };

            # nvf config — ./nvf.nix keeps its LazyVim-parity map and notes
            # where nvf and the old nixvim + LazyVim setup differ.
            programs.nvf = import ./nvf.nix {
              inherit
                pkgs
                lib
                nvf
                datastar-nvim
                everforest-nvim
                flexoki-neovim
                matteblack-nvim
                ;
            };

            # markdownlint-cli2 (run by the markdown tooling via conform/nvim-lint):
            # ignore the line-length rule MD013 — markdown files are soft-wrapped in
            # the editor instead of being hard-wrapped at a column limit.
            # markdownlint-cli2 discovers this file automatically from the home dir.
            home.file.".markdownlint.json".text = builtins.toJSON {
              MD013 = false;
            };

            # gcc for building native modules, tree-sitter CLI, and dev packages
            home.packages = with pkgs; [
              bootdev-cli
              gcc
              gh
              go
              python3
              tree-sitter
              uv
            ];
          };
        };
    };
}
