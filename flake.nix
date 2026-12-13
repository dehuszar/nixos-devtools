# dev flake
# Development environment: Neovim via nixvim + LazyVim or nvf (toggle with
# `devtools.editor`), Go and python toolchains, git, bootdev-cli, and more.
# Exposed as a home-manager module.
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    nixvim = {
      url = "github:nix-community/nixvim";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # nvf — LazyVim-free migration target (devtools.editor = "nvf").
    # Keeps its own locked nixpkgs (deliberate: nvf tests plugins against
    # the revision it ships; see migration review notes).
    nvf.url = "github:NotAShelf/nvf";

    # Plugins for the nvf config that are in neither nixpkgs nor nvf's pins.
    datastar-nvim = {
      url = "github:WillEhrendreich/datastar.nvim";
      flake = false;
    };
    dooing = {
      url = "github:atiladefreitas/dooing";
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
      nixvim,
      nvf,
      datastar-nvim,
      dooing,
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
        {
          config,
          lib,
          pkgs,
          ...
        }:
        let
          editor = config.devtools.editor;
        in
        {
          options.devtools.editor = lib.mkOption {
            type = lib.types.enum [
              "nixvim"
              "nvf"
            ];
            default = "nvf";
            description = ''
              Which framework builds the Neovim configuration.
              "nixvim" = current nixvim + LazyVim setup (unchanged).
              "nvf"    = nvf migration (./nvf.nix), LazyVim not included.
              Flip one line at the call site to switch; only one framework
              is ever applied at a time.
            '';
          };

          imports = [
            nixvim.homeModules.nixvim
            nvf.homeModules.nvf
          ];

          config = {
            programs.direnv = {
              enable = true;
              enableBashIntegration = true;
              nix-direnv.enable = true;
            };

            programs.nixvim = lib.mkIf (editor == "nixvim") {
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
                -- Avoid double-formatting in biome projects: prettier will only run
                -- where a prettier config file is actually found (prettier's own
                -- --find-config-path), so biome-check wins in biome projects and
                -- prettier covers filetypes biome can't parse (markdown, yaml,
                -- html, handlebars, less).
                vim.g.lazyvim_prettier_needs_config = true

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

                    -- Colourscheme: wallust first (rendered by wallust to
                    -- ~/.local/share/nvim/site/colors/wallust.lua, on rtp; the
                    -- file self-reloads via inotify while nvim runs), everforest
                    -- as the fallback for fresh machines / failed renders.
                    -- NOTE: this LazyVim version feeds opts.colorscheme
                    -- straight into vim.cmd.colorscheme() — a LIST errors
                    -- ("Wrong number of arguments") and falls back to habamax;
                    -- strings and functions are what it accepts.
                    { "neanias/everforest-nvim" },
                    {
                      "LazyVim/LazyVim",
                      opts = {
                        colorscheme = function()
                          if not pcall(vim.cmd.colorscheme, "wallust") then
                            vim.cmd.colorscheme("everforest")
                          end
                        end,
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

                    -- Conform.nvim: per-filetype formatter wiring
                    {
                      "stevearc/conform.nvim",
                      ---@param opts conform.setupOpts
                      opts = function(_, opts)
                        opts.formatters_by_ft = opts.formatters_by_ft or {}
                        opts.formatters = opts.formatters or {}

                        -- nix/hcl/templ/go pins.
                        -- NOTE: conform's built-in HCL formatter is named "hcl"
                        -- (it runs the hclfmt binary); goimports is not in nixpkgs,
                        -- gopls organizes imports via LSP instead.
                        opts.formatters_by_ft.nix = { "nixfmt" }
                        opts.formatters_by_ft.hcl = { "hcl" }
                        opts.formatters_by_ft.templ = { "templ" }
                        opts.formatters_by_ft.go = { "gofumpt" }

                        -- conform's built-in sqlfluff requires a .sqlfluff /
                        -- pyproject.toml root file to be "available". The binary
                        -- comes from nixvim extraPackages, so drop the root-dir
                        -- requirement and pass the dialect explicitly.
                        opts.formatters.sqlfluff = {
                          require_cwd = false,
                          args = { "format", "--dialect", "sqlite", "-" },
                        }

                        -- Use the prettier daemon first (much faster; no node
                        -- startup per save), falling back to the prettier CLI.
                        -- Mirror LazyVim's lazyvim_prettier_needs_config gate so
                        -- prettier(d) never fights biome-check in biome projects.
                        opts.formatters.prettierd = {
                          condition = function(_, ctx)
                            if vim.g.lazyvim_prettier_needs_config == true then
                              vim.fn.system({ "prettier", "--find-config-path", ctx.filename })
                              return vim.v.shell_error == 0
                            end
                            return true
                          end,
                        }

                        -- Replace the bare "prettier" entries that the
                        -- formatting.prettier extra appended with a fallback
                        -- chain { "prettierd", "prettier" } (conform nested-list
                        -- syntax: use the first available formatter).
                        for _, list in pairs(opts.formatters_by_ft) do
                          for i, name in ipairs(list) do
                            if name == "prettier" then
                              list[i] = { "prettierd", "prettier" }
                            end
                          end
                        end
                      end,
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
                prettier # conform's "prettier"/markdown/json/yaml formatting
                shfmt # shell script formatting
                fish # provides fish_indent for .fish files
                markdown-toc # TOC regeneration (only runs with a <!-- toc --> marker)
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

            # nvf migration — see ./nvf.nix for the LazyVim-parity map
            programs.nvf = lib.mkIf (editor == "nvf") (
              import ./nvf.nix {
                inherit
                  pkgs
                  lib
                  nvf
                  datastar-nvim
                  dooing
                  everforest-nvim
                  flexoki-neovim
                  matteblack-nvim
                  ;
              }
            );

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
