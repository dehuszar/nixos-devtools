# dev flake
#
# Development environment: nixvim + LazyVim config, Go and python toolchains,
# git, bootdev-cli, and more.  Exposed as a home-manager module.
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    nixvim = {
      url = "github:nix-community/nixvim";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixvim,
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
      homeManagerModules.dev = { pkgs, ... }: {
        imports = [ nixvim.homeModules.nixvim ];

        programs.direnv = {
          enable = true;
          enableBashIntegration = true;
          nix-direnv.enable = true;
        };

        programs.nixvim = {
          enable = true;
          defaultEditor = true;

          # Use the same nixpkgs as the rest of the system
          nixpkgs.source = pkgs.path;

          # ── Leader key & base opts ──
          globals.mapleader = " ";

          opts = {
            relativenumber = true;
            number = true;
          };

          # ── Markdown: auto soft-wrap long lines, ignore line-length limits ──
          autoCmd = [
            {
              event = [ "FileType" ];
              pattern = [ "markdown" ];
              desc = "Soft-wrap markdown; no textwidth/colorcolumn limits";
              callback.__raw = ''
                function()
                  -- visually wrap long lines at word boundaries
                  vim.opt_local.wrap = true
                  vim.opt_local.linebreak = true
                  vim.opt_local.breakindent = true
                  vim.opt_local.showbreak = "  "
                  -- ignore line-length: no hard wrapping, no column guide
                  vim.opt_local.textwidth = 0
                  vim.opt_local.colorcolumn = ""
                end
              '';
            }
          ];

          # ── lazy.nvim (installed by nixvim, configured by LazyVim) ──
          plugins.lazy.enable = true;

          # ── Treesitter ──
          plugins.treesitter = {
            enable = true;
            nixvimInjections = true;
            # templ parser/queries ship with nixpkgs' nvim-treesitter;
            # register the parser for the templ filetype
            languageRegister.templ = "templ";
          };

          # *.templ → filetype templ
          filetype.extension.templ = "templ";

          # ── LazyVim + extras via lazy.nvim spec ──
          extraConfigLuaPre = ''
            require("lazy").setup({
              spec = {
                -- LazyVim distribution
                { "LazyVim/LazyVim", import = "lazyvim.plugins" },

                -- The following configs are needed for fixing lazyvim on nix
                -- disable mason.nvim, use config.extraPackages
                { "mason-org/mason-lspconfig.nvim", enabled = false },
                { "mason-org/mason.nvim", enabled = false },

                -- LazyVim extras
                -- (only extras that actually exist upstream; verify with :LazyExtras)
                { import = "lazyvim.plugins.extras.coding.mini-surround" },
                { import = "lazyvim.plugins.extras.editor.fzf" },
                { import = "lazyvim.plugins.extras.editor.neo-tree" },
                { import = "lazyvim.plugins.extras.formatting.prettier" },
                { import = "lazyvim.plugins.extras.lang.ansible" },
                { import = "lazyvim.plugins.extras.lang.go" },
                { import = "lazyvim.plugins.extras.lang.json" },
                { import = "lazyvim.plugins.extras.lang.markdown" },
                { import = "lazyvim.plugins.extras.lang.python" },
                { import = "lazyvim.plugins.extras.lang.rust" },
                { import = "lazyvim.plugins.extras.lang.sql" },
                { import = "lazyvim.plugins.extras.lang.terraform" },
                { import = "lazyvim.plugins.extras.lang.toml" },
                { import = "lazyvim.plugins.extras.lang.typescript.biome" },
                { import = "lazyvim.plugins.extras.lang.yaml" },
                { import = "lazyvim.plugins.extras.lang.zig" },
                -- Note: LazyVim has no templ extra; templ support is wired up
                -- via nixvim lsp.servers.templ + treesitter + filetype below.

                -- Colourscheme
                { "neanias/everforest-nvim" },
                {
                  "LazyVim/LazyVim",
                  opts = {
                    colorscheme = "everforest",
                    background = "soft",
                  },
                },

                -- All theme plugins available for hot-reloading (lazy-loaded)
                { "ribru17/bamboo.nvim", lazy = true, priority = 1000 },
                { "catppuccin/nvim", name = "catppuccin", lazy = true, priority = 1000 },
                { "sainnhe/everforest", lazy = true, priority = 1000 },
                { "kepano/flexoki-neovim", lazy = true, priority = 1000 },
                { "ellisonleao/gruvbox.nvim", lazy = true, priority = 1000 },
                { "rebelot/kanagawa.nvim", lazy = true, priority = 1000 },
                { "tahayvr/matteblack.nvim", lazy = true, priority = 1000 },
                { "loctvl842/monokai-pro.nvim", lazy = true, priority = 1000 },
                { "shaunsingh/nord.nvim", lazy = true, priority = 1000 },
                { "rose-pine/neovim", name = "rose-pine", lazy = true, priority = 1000 },
                { "folke/tokyonight.nvim", lazy = true, priority = 1000 },

                -- datastar.nvim
                {
                  "WillEhrendreich/datastar.nvim",
                  ft = { "html" },
                  opts = {},
                },

                -- Snacks: show hidden files in picker
                {
                  "folke/snacks.nvim",
                  opts = {
                    picker = {
                      hidden = true,
                      sources = {
                        files = {
                          hidden = true,
                        },
                      },
                    },
                    dashboard = {
                      preset = {
                        keys = {
                          { icon = " ", key = "f", desc = "Find File", action = ":lua Snacks.dashboard.pick('files')" },
                          { icon = " ", key = "n", desc = "New File", action = ":ene | startinsert" },
                          { icon = " ", key = "g", desc = "Find Text", action = ":lua Snacks.dashboard.pick('live_grep')" },
                          { icon = " ", key = "r", desc = "Recent Files", action = ":lua Snacks.dashboard.pick('oldfiles')" },
                          { icon = " ", key = "c", desc = "Config", action = ":lua Snacks.dashboard.pick('files', {cwd = vim.fn.stdpath('config')})" },
                          { icon = " ", key = "s", desc = "Restore Session", section = "session" },
                          { icon = " ", key = "p", desc = "Projects", action = ":lua Snacks.picker.projects()" },
                          { icon = " ", key = "x", desc = "Lazy Extras", action = ":LazyExtras" },
                          { icon = "󰒲 ", key = "l", desc = "Lazy", action = ":Lazy" },
                          { icon = " ", key = "q", desc = "Quit", action = ":qa" },
                        },
                      },
                    },
                    scroll = {
                      enabled = false,
                    },
                  },
                },

                -- Disable LazyVim news alerts
                {
                  "LazyVim/LazyVim",
                  opts = {
                    news = {
                      lazyvim = false,
                      neovim = false,
                    },
                  },
                },

                -- Conform.nvim: configure nixfmt for Nix files
                {
                  "stevearc/conform.nvim",
                  opts = {
                    formatters_by_ft = {
                      nix = { "nixfmt" },
                      hcl = { "hclfmt" },
                      templ = { "templ" },
                    },
                    formatters = {
                      -- conform's built-in sqlfluff requires a .sqlfluff /
                      -- pyproject.toml root file to be "available".
                      -- The binary comes from nixvim extraPackages, so drop
                      -- the root-dir requirement and pass the dialect explicitly.
                      sqlfluff = {
                        require_cwd = false,
                        args = { "format", "--dialect", "sqlite", "-" },
                      },
                    },
                  },
                },
              },

              -- Write lockfile to state dir (nix store is read-only)
              lockfile = vim.fn.stdpath("state") .. "/lazy-lock.json",

              defaults = {
                lazy = false,
                version = false,
              },

              install = {
                colorscheme = { "tokyonight", "habamax" },
              },

              checker = {
                enabled = true,
                notify = false,
              },

              performance = {
                rtp = {
                  disabled_plugins = {
                    "gzip",
                    "tarPlugin",
                    "tohtml",
                    "tutor",
                    "zipPlugin",
                  },
                },
              },
            })
          '';

          # ── Transparency autocmd ──
          extraConfigLuaPost = ''
            vim.api.nvim_create_autocmd("ColorScheme", {
              callback = function()
                local make_transparent = function(name)
                  local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = name, link = false })
                  if ok and hl then
                    hl.bg = nil
                    vim.api.nvim_set_hl(0, name, hl)
                  end
                end

                local groups = {
                  "Normal", "NormalFloat", "FloatBorder", "Pmenu", "Terminal",
                  "EndOfBuffer", "FoldColumn", "Folded", "SignColumn", "LineNr",
                  "CursorLineNr", "NormalNC", "WhichKeyFloat", "TelescopeBorder",
                  "TelescopeNormal", "TelescopePromptBorder", "TelescopePromptTitle",
                  "NeoTreeNormal", "NeoTreeNormalNC", "NeoTreeVertSplit",
                  "NeoTreeWinSeparator", "NeoTreeEndOfBuffer",
                  "NvimTreeNormal", "NvimTreeVertSplit", "NvimTreeEndOfBuffer",
                  "NotifyINFOBody", "NotifyERRORBody", "NotifyWARNBody",
                  "NotifyTRACEBody", "NotifyDEBUGBody", "NotifyINFOTitle",
                  "NotifyERRORTitle", "NotifyWARNTitle", "NotifyTRACETitle",
                  "NotifyDEBUGTitle", "NotifyINFOBorder", "NotifyERRORBorder",
                  "NotifyWARNBorder", "NotifyTRACEBorder", "NotifyDEBUGBorder",
                }

                for _, name in ipairs(groups) do
                  make_transparent(name)
                end
              end,
            })

            -- Apply immediately on first load
            vim.api.nvim_exec_autocmds("ColorScheme", { modeline = false })
          '';

          # ── LSP servers ──
          lsp.servers = {
            lua_ls.enable = true;
            pyright.enable = true;
            ts_ls.enable = false; # disabled: nixpkgs pnpmDeps hash is broken
            jsonls.enable = true;
            yamlls.enable = true;
            taplo.enable = true;
            marksman.enable = true;
            ansiblels.enable = true;
            terraformls.enable = true;
            rust_analyzer.enable = true;
            zls.enable = true;
            biome.enable = true;
            nil.enable = true;
            gopls.enable = true;
            templ.enable = true; # `templ lsp`, binary from extraPackages
          };

          # ── Extra packages (LSP binaries, formatters, tools) ──
          extraPackages = with pkgs; [
            # LSP servers
            lua-language-server
            pyright
            # typescript-language-server  # TODO: re-enable after nixpkgs pnpmDeps hash is fixed (sha256-MUSxDMlbG21KSesGdEvqa2kEpuVfLlXRUX1qV/FGsSo= → sha256-xR/EF60lVBsITKgH7wCM2wHM46PFQevD51KfCENSUH4=)
            vscode-json-languageserver
            yaml-language-server
            taplo
            marksman
            markdownlint-cli2
            ansible-language-server
            sqls
            terraform-ls
            rust-analyzer
            zls
            biome
            nil
            gopls
            templ # templ language server (templ lsp) + formatter (templ fmt)

            # Linters
            statix
            deadnix
            golangci-lint # used by nvim-lint via extras.lang.go

            # Formatters
            gofumpt # used by conform.nvim + gopls via extras.lang.go
            # goimports removed from nixpkgs; gopls handles import organization
            stylua
            black
            prettierd
            hclfmt
            nixfmt
            rustfmt
            terraform
            zig
            sqlfluff
            ansible-lint

            # Tools
            ripgrep
            fd
            fzf
            lazygit
          ];
        };

        # markdownlint-cli2 (run by LazyVim's markdown extra via conform/nvim-lint):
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
}
