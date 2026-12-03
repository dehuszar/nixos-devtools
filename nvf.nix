# nvf (https://github.com/NotAShelf/nvf) configuration for the dev flake.
#
# This is the LazyVim-parity migration of the nixvim config in flake.nix:
# nvf-native modules first, escape hatches (lsp.servers, extraPlugins,
# luaConfigRC) only where nvf has no module.  LazyVim itself is NOT used.
#
# Parity map (current nixvim+LazyVim -> nvf):
#   mason (disabled)            -> nvf ships no mason at all
#   lang extras                 -> languages.<lang> modules
#   fzf extra                   -> vim.fzf-lua
#   neo-tree extra              -> vim.filetree.neo-tree
#   mini-surround extra         -> vim.mini.surround
#   formatting.prettier extra   -> conform-nvim + per-language prettier format
#   blink.cmp (LazyVim core)    -> vim.autocomplete.blink-cmp
#   lualine / gitsigns /        -> statusline.lualine / git.enable /
#   nvim-lint (extras)            diagnostics presets via enableExtraDiagnostics
#   <leader>gg lazygit          -> terminal.toggleterm.lazygit (same key)
#   ansible / biome-as-LSP      -> dropped (signed off in migration review)
#   templ (LSP/fmt/ts/ft)       -> lsp.servers.templ + conform + grammars
#   wallust-first colorscheme   -> luaConfigRC.wallust-theme (runtime, no rebuilds)
{
  pkgs,
  lib,
  nvf,
  datastar-nvim,
  everforest-nvim,
  flexoki-neovim,
  matteblack-nvim,
}:
let
  inherit (lib.generators) mkLuaInline;
  dag = nvf.lib.nvim.dag;

  # Plugins not packaged in nixpkgs and not pinned by nvf; built from the
  # flake inputs so they are locked and hash-pinned.
  buildPlugin =
    pname: src:
    pkgs.vimUtils.buildVimPlugin {
      inherit pname src;
      version = "unstable";
    };
in
{
  enable = true;
  defaultEditor = true;

  settings.vim = {
    # ── Leader key & base opts ──
    globals.mapleader = " ";

    options = {
      number = true;
      relativenumber = true;
      # which-key pops the menu after 500ms of leader-idle (LazyVim did the
      # same; the Neovim default is a sluggish 1000ms)
      timeoutlen = 500;
    };

    # *.templ -> filetype templ
    filetype.extension.templ = "templ";

    # ── Core feature modules (replaces LazyVim core + extras) ──
    autocomplete.blink-cmp.enable = true;
    autopairs.nvim-autopairs.enable = true;
    binds.whichKey.enable = true;
    comments.comment-nvim.enable = true;
    dashboard.alpha.enable = true;
    filetree.neo-tree.enable = true;
    formatter.conform-nvim.enable = true;
    fzf-lua.enable = true;
    git.enable = true; # brings gitsigns (LazyVim's own choice) by default
    git.octo-nvim.enable = true; # GitHub PRs/issues in-editor (new, walkthrough pending)
    lsp.enable = true;
    # LSP format fallback after conform, like today's conform+lsp setup
    lsp.formatOnSave = true;
    mini.surround.enable = true;
    mini.bufremove.enable = true; # <leader>bd buffer closing, like LazyVim
    # mini.move powers the +Windows move/resize maps below; its default
    # window keys (<C-arrows>, <A-arrows>) are disabled so the <leader>
    # bindings are the only entry points (no surprise global remaps).
    mini.move = {
      enable = true;
      setupOpts.mappings = {
        window_move = {
          left = false;
          right = false;
          up = false;
          down = false;
        };
        window_resize = {
          left = false;
          right = false;
          up = false;
          down = false;
        };
      };
    };
    statusline.lualine.enable = true;
    terminal.toggleterm = {
      enable = true;
      # lazygit in a floating terminal on <leader>gg — same binding LazyVim used
      lazygit.enable = true;
    };
    visuals.indent-blankline.enable = true;

    # Snacks: keep picker hidden-files behavior; scroll off (as today)
    utility.snacks-nvim = {
      enable = true;
      setupOpts = {
        picker = {
          hidden = true;
          sources = {
            files = {
              hidden = true;
            };
          };
        };
        scroll = {
          enabled = false;
        };
      };
    };

    # ── LazyVim-style <leader> layer ──
    # nvf ships plugins but (deliberately) not a distro keymap layer, so the
    # which-key menu starts sparse: only module-provided maps show up (l*,
    # h*, t*, c*, gg, o*).  These mappings recreate the LazyVim core set on
    # the plugins actually installed here (fzf-lua pickers, neo-tree,
    # mini.bufremove).  Group labels come from binds.whichKey.register.
    keymaps = [
      # +Find — fzf-lua (was: telescope via LazyVim's fzf extra)
      {
        key = "<leader>ff";
        mode = "n";
        action = "<cmd>FzfLua files<cr>";
        desc = "Find files";
      }
      {
        key = "<leader>fg";
        mode = "n";
        action = "<cmd>FzfLua live_grep<cr>";
        desc = "Live grep";
      }
      {
        key = "<leader>fb";
        mode = "n";
        action = "<cmd>FzfLua buffers<cr>";
        desc = "Buffer list";
      }
      {
        key = "<leader>fr";
        mode = "n";
        action = "<cmd>FzfLua oldfiles<cr>";
        desc = "Recent files";
      }
      {
        key = "<leader>fh";
        mode = "n";
        action = "<cmd>FzfLua help_tags<cr>";
        desc = "Help";
      }
      {
        key = "<leader>:";
        mode = "n";
        action = "<cmd>FzfLua commands<cr>";
        desc = "Command palette";
      }
      {
        key = "<leader>;";
        mode = "n";
        action = "<cmd>FzfLua keymaps<cr>";
        desc = "Keymap browser";
      }

      # +Buffers
      {
        key = "<leader>bb";
        mode = "n";
        action = "<cmd>b #<cr>";
        desc = "Switch to other buffer";
      }
      {
        key = "<leader>bd";
        mode = "n";
        lua = true;
        action = "function() require('mini.bufremove').delete() end";
        desc = "Delete buffer";
      }
      {
        key = "<S-h>";
        mode = "n";
        action = "<cmd>bprevious<cr>";
        desc = "Prev buffer";
      }
      {
        key = "<S-l>";
        mode = "n";
        action = "<cmd>bnext<cr>";
        desc = "Next buffer";
      }

      # +Explorer
      {
        key = "<leader>e";
        mode = "n";
        action = "<cmd>Neotree toggle<cr>";
        desc = "Explorer (neo-tree) toggle";
      }

      # +Windows (LazyVim core)
      {
        key = "<C-h>";
        mode = [
          "n"
          "t"
        ];
        action = "<C-w>h";
        desc = "Go to left window";
      }
      {
        key = "<C-j>";
        mode = [
          "n"
          "t"
        ];
        action = "<C-w>j";
        desc = "Go to lower window";
      }
      {
        key = "<C-k>";
        mode = [
          "n"
          "t"
        ];
        action = "<C-w>k";
        desc = "Go to upper window";
      }
      {
        key = "<C-l>";
        mode = [
          "n"
          "t"
        ];
        action = "<C-w>l";
        desc = "Go to right window";
      }
      # +Windows — a real submenu (which-key only renders groups that have
      # bound children; a bare register label shows nothing).
      {
        key = "<leader>wh";
        mode = [
          "n"
          "t"
        ];
        action = "<C-w>h";
        desc = "Go to left window";
      }
      {
        key = "<leader>wj";
        mode = [
          "n"
          "t"
        ];
        action = "<C-w>j";
        desc = "Go to lower window";
      }
      {
        key = "<leader>wk";
        mode = [
          "n"
          "t"
        ];
        action = "<C-w>k";
        desc = "Go to upper window";
      }
      {
        key = "<leader>wl";
        mode = [
          "n"
          "t"
        ];
        action = "<C-w>l";
        desc = "Go to right window";
      }
      {
        key = "<leader>ws";
        mode = "n";
        action = "<C-w>s";
        desc = "Split window below";
      }
      {
        key = "<leader>wv";
        mode = "n";
        action = "<C-w>v";
        desc = "Split window right";
      }
      {
        key = "<leader>w=";
        mode = "n";
        action = "<C-w>=";
        desc = "Equalize windows";
      }
      {
        key = "<leader>wd";
        mode = "n";
        action = "<C-w>c";
        desc = "Close window";
      }
      # Move / resize windows (mini.move; LazyVim's <leader>H/J/K/L + arrows)
      {
        key = "<leader>H";
        mode = "n";
        lua = true;
        action = "function() require('mini.move').window_move('left') end";
        desc = "Move window left";
      }
      {
        key = "<leader>J";
        mode = "n";
        lua = true;
        action = "function() require('mini.move').window_move('down') end";
        desc = "Move window down";
      }
      {
        key = "<leader>K";
        mode = "n";
        lua = true;
        action = "function() require('mini.move').window_move('up') end";
        desc = "Move window up";
      }
      {
        key = "<leader>L";
        mode = "n";
        lua = true;
        action = "function() require('mini.move').window_move('right') end";
        desc = "Move window right";
      }
      {
        key = "<leader><Left>";
        mode = "n";
        action = "<cmd>vertical resize -5<cr>";
        desc = "Resize window: narrower";
      }
      {
        key = "<leader><Right>";
        mode = "n";
        action = "<cmd>vertical resize +5<cr>";
        desc = "Resize window: wider";
      }
      {
        key = "<leader><Down>";
        mode = "n";
        action = "<cmd>resize +2<cr>";
        desc = "Resize window: taller";
      }
      {
        key = "<leader><Up>";
        mode = "n";
        action = "<cmd>resize -2<cr>";
        desc = "Resize window: shorter";
      }
      # Save lives on <leader>s (LazyVim convention): keeping it on <leader>w
      # collided with the +Windows group label — a mapping AND a group on the
      # same prefix makes which-key stall on the prefix for timeoutlen.
      {
        key = "<leader>s";
        mode = "n";
        action = "<cmd>w<cr>";
        desc = "Save file";
      }

      # +Quit
      {
        key = "<leader>q";
        mode = "n";
        lua = true;
        action = ''
          function()
            -- LazyVim's "close buffer": fall back to :q when it is the last one
            if vim.fn.winnr('$') == 1 and vim.fn.bufnr('$') == 1 then
              vim.cmd.quit()
            else
              require('mini.bufremove').delete()
            end
          end
        '';
        desc = "Close buffer";
      }
      {
        key = "<leader>Q";
        mode = "n";
        action = "<cmd>confirm q a<cr>";
        desc = "Quit Neovim (confirm)";
      }

      # +UI
      {
        key = "<leader>uv";
        mode = "n";
        lua = true;
        action = "function() vim.wo.wrap = not vim.wo.wrap end";
        desc = "Toggle line wrap";
      }
      {
        key = "<leader>ul";
        mode = "n";
        lua = true;
        action = "function() vim.wo.relativenumber = not vim.wo.relativenumber end";
        desc = "Toggle relative line numbers";
      }
      {
        key = "<leader>us";
        mode = "n";
        lua = true;
        action = "function() vim.wo.spell = not vim.wo.spell end";
        desc = "Toggle spell check";
      }
    ];

    # which-key group headers (the "+Menu" rows LazyVim registered en masse)
    binds.whichKey.register = {
      "<leader>b" = "+Buffers";
      "<leader>c" = "+Conflicts"; # git-conflict's ours/theirs/both/none
      "<leader>e" = "+Explorer";
      "<leader>f" = "+Find";
      "<leader>g" = "+Git"; # gg = lazygit
      "<leader>h" = "+Gitsigns";
      "<leader>l" = "+LSP";
      "<leader>o" = "+Octo";
      "<leader>q" = "+Quit";
      "<leader>t" = "+Git Toggles"; # gitsigns blame/deleted toggles
      "<leader>u" = "+UI";
      "<leader>w" = "+Windows"; # group header; children are the w* maps
    };

    # ── Treesitter ──
    # templ parser ships with nixpkgs' nvim-treesitter; language modules pull
    # their own grammars via languages.enableTreesitter.
    treesitter = {
      enable = true;
      grammars = [ pkgs.vimPlugins.nvim-treesitter.grammarPlugins.templ ];
    };

    # ── LSP servers ──
    # Everything with an nvf preset is enabled through the language modules
    # below.  templ (`templ lsp`, binary from vim.extraPackages) has no
    # preset, so it is configured through vim.lsp.servers directly.
    lsp.servers.templ = {
      cmd = [
        "templ"
        "lsp"
      ];
      filetypes = [ "templ" ];
      root_markers = [
        "go.mod"
        ".git"
      ];
    };

    # ── Languages (replaces the 16 LazyVim lang/formatting extras) ──
    # format.enable = true forces conform formatting even with LSP enabled
    # (nvf defaults it off when the server can format; we keep today's
    # conform-first behavior).  ansible/biome-as-LSP dropped by review.
    languages = {
      enableFormat = true;
      enableTreesitter = true;
      enableExtraDiagnostics = true; # nvim-lint layer: golangci-lint, statix, deadnix, markdownlint

      bash = {
        enable = true;
        lsp.enable = false; # shfmt formatting only, as today
        # shellcheck is new vs today (formatting parity only, no extra linter)
        extraDiagnostics.enable = false;
      };
      go = {
        enable = true;
        format = {
          enable = true;
          type = [ "gofumpt" ]; # matches current conform pin
        };
      };
      hcl = {
        enable = true;
        lsp.servers = [ "terraform-ls" ]; # nvf defaults to tofu-ls
        format = {
          enable = true;
          type = [ "hclfmt" ];
        };
      };
      json = {
        enable = true;
        format = {
          enable = true;
          type = [ "prettier" ];
        };
      };
      lua = {
        enable = true; # lua-language-server + stylua
        extraDiagnostics.enable = false; # no luacheck today
      };
      markdown = {
        enable = true;
        format = {
          enable = true;
          type = [ "prettier" ];
        };
      };
      nix = {
        enable = true;
        format = {
          enable = true;
          type = [ "nixfmt" ]; # nvf defaults to alejandra
        }; # nil LSP is the module default
      };
      python = {
        enable = true;
        format.enable = true; # basedpyright (nvf default, approved) + black
        extraDiagnostics.enable = false; # no mypy today
      };
      rust = {
        enable = true; # rust-analyzer + rustfmt
      };
      sql = {
        enable = true; # sqls + sqlfluff (dialect tweak in conform-extras below)
        extraDiagnostics.enable = false; # sqlfluff formats today, not lints
      };
      terraform = {
        enable = true;
        lsp.servers = [ "terraform-ls" ]; # nvf defaults to tofu-ls
        format = {
          enable = true;
          type = [ "terraform" ];
        };
      };
      toml = {
        enable = true; # taplo LSP + taplo fmt
        extraDiagnostics.enable = false; # no tombi today
      };
      typescript = {
        enable = true;
        # ts_ls was disabled on nixvim due to a nixpkgs pnpmDeps hash break;
        # nvf resolves it from its own nixpkgs.  biome runs via conform
        # (biome-check); biome-as-LSP dropped by review.
        lsp.servers = [ "typescript-language-server" ];
        format = {
          enable = true;
          type = [
            "biome-check"
            "prettier"
          ];
        };
        extraDiagnostics.enable = false; # no eslint_d today (biome covered diagnostics)
      };
      yaml = {
        enable = true;
        format = {
          enable = true;
          type = [ "prettier" ];
        };
      };
      zig = {
        enable = true; # zls + zig fmt
      };
    };

    # ── Autocmds ──
    autocmds = [
      {
        event = [ "FileType" ];
        pattern = [ "markdown" ];
        desc = "Soft-wrap markdown; no textwidth/colorcolumn limits";
        callback = mkLuaInline ''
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

    # ── Post-plugin Lua wiring ──
    luaConfigRC = {
      # Wallust owns the colorscheme at runtime: the generated file lives in
      # ~/.local/share/nvim/site (on the rtp), so theme changes never require
      # a flake rebuild.  everforest is the fallback for fresh machines /
      # failed renders.  Transparency autocmd is ported verbatim.
      wallust-theme = dag.entryAfter [ "pluginConfigs" ] ''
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

        -- Colorscheme: wallust first, everforest fallback.
        if not pcall(vim.cmd.colorscheme, "wallust") then
          pcall(vim.cmd.colorscheme, "everforest")
        end

        vim.api.nvim_exec_autocmds("ColorScheme", { modeline = false })
      '';

      # Conform runtime rewrite, ported from the LazyVim opts function.
      # Replace the bare "prettier" entries produced by the language modules
      # with a { "prettierd", "prettier" } fallback chain (daemon first: no
      # node startup per save).  The prettierd condition (config above) keeps
      # prettier(d) out of biome projects, replacing the old
      # vim.g.lazyvim_prettier_needs_config gate.  Runs after conform's lazy
      # setup (lz.n registers its User LazyFile hook before pluginConfigs)
      # and on VimEnter as a safety net; idempotent, so repeat fires are free.
      conform-extras = dag.entryAfter [ "pluginConfigs" ] ''
        local function prettier_chains()
          local ok, conform = pcall(require, "conform")
          if not ok then return end
          for _, list in pairs(conform.formatters_by_ft) do
            for i, name in ipairs(list) do
              if name == "prettier" then
                list[i] = { "prettierd", "prettier" }
              end
            end
          end
        end

        vim.api.nvim_create_autocmd("User", {
          pattern = "LazyFile",
          callback = prettier_chains,
          desc = "conform: prettier -> { prettierd, prettier } fallback chains",
        })
        vim.api.nvim_create_autocmd("VimEnter", {
          callback = prettier_chains,
          desc = "conform: fallback chains safety net (no LazyFile fired)",
        })
      '';
    };

    # Conform: formatter definitions + per-filetype chains that need
    # fallback-group syntax.  Ported from the LazyVim opts function:
    #  - templ formatter pin
    #  - sqlfluff: conform's built-in requires a .sqlfluff/pyproject.toml
    #    root file; the binary comes from the wrapper, so relax that and pin
    #    the dialect.
    #  - prettierd daemon first (no node startup per save), gated on a
    #    discoverable prettier config so it never fights biome-check in
    #    biome projects (this replaces vim.g.lazyvim_prettier_needs_config).
    #  - the prettierd -> prettier fallback chain (conform nested-list
    #    syntax) is rewritten at runtime in luaConfigRC.conform-extras:
    #    formatters_by_ft merges language-module definitions in a way where
    #    neither mkForce nor a raised override priority wins per-key, so the
    #    rewrite happens on the live conform table after setup instead.
    formatter.conform-nvim.setupOpts.formatters = {
      prettierd.condition = mkLuaInline ''
        function(_, ctx)
          vim.fn.system({ "prettier", "--find-config-path", ctx.filename })
          return vim.v.shell_error == 0
        end
      '';
      sqlfluff = {
        require_cwd = false;
        args = [
          "format"
          "--dialect"
          "sqlite"
          "-"
        ];
      };
    };
    # templ has no language module, so this pin merges in without conflict
    formatter.conform-nvim.setupOpts.formatters_by_ft.templ = [ "templ" ];

    # ── Plugins nvf has no module for ──
    # Theme set: kept (lazy-loadable at runtime, like today) so the 11-theme
    # hot-swap list survives; wallust remains the actual source of truth.
    extraPlugins =
      let
        theme =
          name: package:
          {
            inherit package;
            setup = "";
          };
      in
      {
        datastar-nvim = {
          package = buildPlugin "datastar.nvim" datastar-nvim;
          setup = "require('datastar').setup({})";
        };

        everforest-nvim = {
          # neanias/everforest-nvim: the `:colorscheme everforest` fallback
          package = buildPlugin "everforest-nvim" everforest-nvim;
          setup = "";
        };

        flexoki = {
          package = buildPlugin "flexoki-neovim" flexoki-neovim;
          setup = "";
        };

        matteblack = {
          package = buildPlugin "matteblack.nvim" matteblack-nvim;
          setup = "";
        };

        bamboo = theme "bamboo" pkgs.vimPlugins.bamboo-nvim;
        catppuccin = theme "catppuccin" pkgs.vimPlugins.catppuccin-nvim;
        everforest = theme "everforest" pkgs.vimPlugins.everforest;
        gruvbox = theme "gruvbox" pkgs.vimPlugins.gruvbox;
        kanagawa = theme "kanagawa" pkgs.vimPlugins.kanagawa-nvim;
        monokai-pro = theme "monokai-pro" pkgs.vimPlugins.monokai-pro-nvim;
        nord = theme "nord" pkgs.vimPlugins.nord-nvim;
        rose-pine = theme "rose-pine" pkgs.vimPlugins.rose-pine;
        tokyonight = theme "tokyonight" pkgs.vimPlugins.tokyonight-nvim;
      };

    # ── Packages the nvf wrapper needs on PATH ──
    # LSP servers/formatters with an nvf module or preset are injected by
    # those modules from nvf's own nixpkgs.  This list carries what no module
    # provides (templ, the prettier daemon/CLI, markdown TOC tooling, fish
    # indent) plus the backend tools fzf/lazy pickers shell out to.
    extraPackages = with pkgs; [
      templ # templ language server (templ lsp) + formatter (templ fmt)
      prettierd
      prettier
      fish # provides fish_indent for .fish files
      markdown-toc # TOC regeneration (only runs with a <!-- toc --> marker)
      ripgrep
      fd
      fzf
      lazygit
    ];
  };
}
