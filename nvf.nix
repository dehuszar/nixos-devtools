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
#   <leader>gg lazygit          -> Snacks.terminal keyed per git repo (see
#                                   terminal.toggleterm + the <leader>gg keymap)
#   ansible / biome-as-LSP      -> dropped (signed off in migration review)
#   templ (LSP/fmt/ts/ft)       -> lsp.servers.templ + conform + grammars
#   wallust-first colorscheme   -> luaConfigRC.wallust-theme (runtime, no rebuilds)
# TODO: Review [NVF Module Options](https://nvf.notashelf.dev/options.html#option-vim.presence.neocord.setupOpts.main_image) to learn what's available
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
      expandtab = true;
      shiftwidth = 2;
      tabstop = 2;
      smartindent = true;
    };

    # *.templ -> filetype templ
    filetype.extension.templ = "templ";

    # ── Core feature modules (replaces LazyVim core + extras) ──
    autocomplete.blink-cmp.enable = true;
    autopairs.nvim-autopairs.enable = true;
    notes.todo-comments.enable = true;
    # flash.nvim: LazyVim's s/S/r/R/<c-s> jump motions — nvf's module ships
    # exactly those default mappings
    utility.motion.flash-nvim.enable = true;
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
      # lazygit module OFF: nvf's toggleterm lazygit terminal is a single
      # instance created without a cwd, so it stays pinned to Neovim's
      # startup directory — with nvim started in a parent folder it can no
      # longer follow the active buffer's repo (LazyVim-era behavior).
      # <leader>gg is re-registered below via Snacks.terminal, which keys a
      # terminal per (cmd, cwd): one lazygit per repo, each in the right one.
      lazygit.enable = false;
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
            grep = {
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

      # +UI (static maps; the Snacks *toggle* family lives in
      # luaConfigRC.snacks-toggles — Snacks.toggle sets its own descs, so
      # those rows appear in which-key automatically)
      {
        key = "<leader>ur";
        mode = "n";
        action = "<cmd>nohlsearch<bar>diffupdate<cr>";
        desc = "Clear search highlight / redraw";
      }
      {
        key = "<leader>ui";
        mode = "n";
        lua = true;
        action = "vim.show_pos";
        desc = "Inspect position";
      }
      {
        key = "<leader>uI";
        mode = "n";
        lua = true;
        action = "function() vim.treesitter.inspect_tree(); vim.api.nvim_input('I') end";
        desc = "Inspect treesitter tree";
      }
      {
        key = "<leader>un";
        mode = "n";
        lua = true;
        action = "function() pcall(require('snacks.notifier').hide) end";
        desc = "Dismiss notifications";
      }

      # ── LSP classic aliases (KEYMAPS.md: kill the gd/gr/K muscle-memory gap) ──
      # Duplicates exist on <leader>l* — both menus stay valid.
      {
        key = "gd";
        mode = "n";
        action = "<cmd>lua vim.lsp.buf.definition()<cr>";
        desc = "Goto definition";
      }
      {
        key = "gD";
        mode = "n";
        action = "<cmd>lua vim.lsp.buf.declaration()<cr>";
        desc = "Goto declaration";
      }
      {
        key = "gy";
        mode = "n";
        action = "<cmd>lua vim.lsp.buf.type_definition()<cr>";
        desc = "Goto type definition";
      }
      {
        key = "gI";
        mode = "n";
        action = "<cmd>lua vim.lsp.buf.implementation()<cr>";
        desc = "Goto implementation";
      }
      {
        key = "gr";
        mode = "n";
        action = "<cmd>lua vim.lsp.buf.references()<cr>";
        desc = "References";
      }
      {
        key = "K";
        mode = "n";
        action = "<cmd>lua vim.lsp.buf.hover()<cr>";
        desc = "Hover";
      }
      {
        key = "gK";
        mode = "n";
        action = "<cmd>lua vim.lsp.buf.signature_help()<cr>";
        desc = "Signature help";
      }
      {
        key = "<leader>ca";
        mode = [
          "n"
          "v"
        ];
        action = "<cmd>lua vim.lsp.buf.code_action()<cr>";
        desc = "Code action";
      }
      {
        key = "<leader>cr";
        mode = "n";
        action = "<cmd>lua vim.lsp.buf.rename()<cr>";
        desc = "Rename symbol";
      }
      {
        key = "<leader>cd";
        mode = "n";
        action = "<cmd>lua vim.diagnostic.open_float()<cr>";
        desc = "Line diagnostics";
      }
      {
        key = "<leader>cR";
        mode = "n";
        lua = true;
        action = "function() pcall(require('snacks.rename').rename_file) end";
        desc = "Rename file (LSP-aware)";
      }
      {
        key = "]]";
        mode = "n";
        lua = true;
        action = "function() local w = require('snacks.words'); if w.is_enabled() then w.jump(vim.v.count1) end end";
        desc = "Next reference";
      }
      {
        key = "[[";
        mode = "n";
        lua = true;
        action = "function() local w = require('snacks.words'); if w.is_enabled() then w.jump(-vim.v.count1) end end";
        desc = "Prev reference";
      }

      # ── +Search (the whole LazyVim s-menu; nvf binds none of it) ──
      {
        key = "<leader>/";
        mode = "n";
        action = "<cmd>FzfLua live_grep<cr>";
        desc = "Grep (root)";
      }
      {
        key = "<leader>sg";
        mode = "n";
        action = "<cmd>FzfLua live_grep<cr>";
        desc = "Grep (root)";
      }
      {
        key = "<leader>sG";
        mode = "n";
        lua = true;
        action = "function() require('fzf-lua').live_grep({ cwd = vim.fn.getcwd() }) end";
        desc = "Grep (cwd)";
      }
      {
        key = "<leader>sw";
        mode = "n";
        lua = true;
        action = "function() require('fzf-lua').grep({ search = vim.fn.expand('<cword>') }) end";
        desc = "Grep word under cursor";
      }
      {
        key = "<leader>ss";
        mode = "n";
        action = "<cmd>FzfLua lsp_symbols<cr>";
        desc = "Goto symbol (document)";
      }
      {
        key = "<leader>sS";
        mode = "n";
        action = "<cmd>FzfLua lsp_workspace_symbols<cr>";
        desc = "Goto symbol (workspace)";
      }
      {
        key = "<leader>sd";
        mode = "n";
        action = "<cmd>FzfLua diagnostics_document<cr>";
        desc = "Document diagnostics";
      }
      {
        key = "<leader>sb";
        mode = "n";
        action = "<cmd>FzfLua buffers<cr>";
        desc = "Buffers";
      }
      {
        key = "<leader>sc";
        mode = "n";
        action = "<cmd>FzfLua command_history<cr>";
        desc = "Command history";
      }
      {
        key = "<leader>sC";
        mode = "n";
        action = "<cmd>FzfLua commands<cr>";
        desc = "Commands";
      }
      {
        key = "<leader>sh";
        mode = "n";
        action = "<cmd>FzfLua help_tags<cr>";
        desc = "Help pages";
      }
      {
        key = "<leader>sk";
        mode = "n";
        action = "<cmd>FzfLua keymaps<cr>";
        desc = "Keymaps";
      }
      {
        key = "<leader>sm";
        mode = "n";
        action = "<cmd>FzfLua marks<cr>";
        desc = "Jump to mark";
      }
      {
        key = "<leader>sj";
        mode = "n";
        action = "<cmd>FzfLua jumps<cr>";
        desc = "Jumplist";
      }
      {
        key = "<leader>sl";
        mode = "n";
        action = "<cmd>FzfLua loclist<cr>";
        desc = "Location list";
      }
      {
        key = "<leader>sq";
        mode = "n";
        action = "<cmd>FzfLua quickfix<cr>";
        desc = "Quickfix list";
      }
      {
        key = "<leader>sM";
        mode = "n";
        action = "<cmd>FzfLua man_pages<cr>";
        desc = "Man pages";
      }
      {
        key = "<leader>sR";
        mode = "n";
        action = "<cmd>FzfLua resume<cr>";
        desc = "Resume last picker";
      }
      {
        key = "<leader>st";
        mode = "n";
        action = "<cmd>TodoFzfLua<cr>";
        desc = "Todo comments";
      }

      # ── Find additions (cwd variants; ff/fg/fb/fr/fh already above) ──
      {
        key = "<leader>fF";
        mode = "n";
        lua = true;
        action = "function() require('fzf-lua').files({ cwd = vim.fn.expand('%:p:h') }) end";
        desc = "Find files (file's dir)";
      }
      {
        key = "<leader>fc";
        mode = "n";
        lua = true;
        action = "function() require('fzf-lua').files({ cwd = vim.fn.stdpath('config') }) end";
        desc = "Find config file";
      }
      {
        key = "<leader><space>";
        mode = "n";
        action = "<cmd>FzfLua files<cr>";
        desc = "Find files";
      }

      # ── Buffers additions ──
      {
        key = "<leader>be";
        mode = "n";
        action = "<cmd>Neotree buffers toggle right<cr>";
        desc = "Buffer explorer (neo-tree)";
      }
      {
        key = "<leader>bo";
        mode = "n";
        lua = true;
        action = "function() for _, b in ipairs(vim.api.nvim_list_bufs()) do if b ~= vim.api.nvim_get_current_buf() and vim.fn.buflisted(b) == 1 then pcall(vim.api.nvim_buf_delete, b, { force = false }) end end end";
        desc = "Delete other buffers";
      }
      {
        key = "[b";
        mode = "n";
        action = "<cmd>bprevious<cr>";
        desc = "Prev buffer";
      }
      {
        key = "]b";
        mode = "n";
        action = "<cmd>bnext<cr>";
        desc = "Next buffer";
      }

      # ── Comment (comment-nvim only ships gcc; LazyVim adds these) ──
      {
        key = "gco";
        mode = "n";
        action = "o<Esc>k";
        desc = "Add comment below";
      }
      {
        key = "gcO";
        mode = "n";
        action = "O<Esc>j";
        desc = "Add comment above";
      }

      # ── Git fzf-lua entries (lazygit stays <leader>gg) ──
      {
        key = "<leader>gs";
        mode = "n";
        action = "<cmd>FzfLua git_status<cr>";
        desc = "Git status";
      }
      {
        key = "<leader>gc";
        mode = "n";
        action = "<cmd>FzfLua git_commits<cr>";
        desc = "Git commits";
      }
      {
        key = "<leader>gf";
        mode = "n";
        action = "<cmd>FzfLua git_bcommits<cr>";
        desc = "Git file history";
      }
      {
        key = "<leader>gl";
        mode = "n";
        action = "<cmd>FzfLua git_commits<cr>";
        desc = "Git log";
      }
      {
        key = "<leader>ge";
        mode = "n";
        action = "<cmd>Neotree git_status<cr>";
        desc = "Git explorer (neo-tree)";
      }
      # ── lazygit on <leader>gg, rooted at the ACTIVE BUFFER's repo ──
      # (git rev-parse walks up from the buffer's dir; falls back to the
      # file's dir / cwd outside any repo).  Snacks.terminal keeps one
      # instance per cwd, so buffers in different repos get their own lazygit.
      {
        key = "<leader>gg";
        mode = "n";
        lua = true;
        action = ''
          function()
            local dir = vim.fn.expand("%:p:h")
            if dir == "" or vim.fn.isdirectory(dir) == 0 then dir = vim.fn.getcwd() end
            local top = vim.fn.system({ "git", "-C", dir, "rev-parse", "--show-toplevel" })
            local cwd = vim.v.shell_error == 0 and vim.fn.trim(top) or dir
            require("snacks").terminal.toggle({ "lazygit" }, {
              cwd = cwd,
              win = { position = "float" },
            })
          end
        '';
        desc = "Lazygit (buffer repo)";
      }
      # gitbrowse equivalents via gitlinker (already installed via git.enable)
      {
        key = "<leader>gB";
        mode = [
          "n"
          "x"
        ];
        lua = true;
        action = "function() require('gitlinker').get_buf_range_url('n', { action_callback = require('gitlinker.actions').open_in_browser }) end";
        desc = "Browse remote (open)";
      }
      {
        key = "<leader>gY";
        mode = [
          "n"
          "x"
        ];
        lua = true;
        action = "function() require('gitlinker').get_buf_range_url('n') end";
        desc = "Browse remote (copy URL)";
      }

      # ── +Tabs (LazyVim's <leader><tab> submenu) ──
      {
        key = "<leader><tab><tab>";
        mode = "n";
        action = "<cmd>tabnew<cr>";
        desc = "New tab";
      }
      {
        key = "<leader><tab>o";
        mode = "n";
        action = "<cmd>tabonly<cr>";
        desc = "Close other tabs";
      }
      {
        key = "<leader><tab>f";
        mode = "n";
        action = "<cmd>tabfirst<cr>";
        desc = "First tab";
      }
      {
        key = "<leader><tab>l";
        mode = "n";
        action = "<cmd>tablast<cr>";
        desc = "Last tab";
      }
      {
        key = "<leader><tab>[";
        mode = "n";
        action = "<cmd>tabprevious<cr>";
        desc = "Prev tab";
      }
      {
        key = "<leader><tab>]";
        mode = "n";
        action = "<cmd>tabnext<cr>";
        desc = "Next tab";
      }
      {
        key = "<leader><tab>d";
        mode = "n";
        action = "<cmd>tabclose<cr>";
        desc = "Close tab";
      }
    ];

    # which-key group headers (the "+Menu" rows LazyVim registered en masse)
    binds.whichKey = {
      enable = true;
      setupOpts.preset = "helix";
      register = {
        "<leader>b" = "+Buffers";
        "<leader>c" = "+Conflicts"; # git-conflict's ours/theirs/both/none
        "<leader>e" = "+Explorer";
        "<leader>f" = "+Find";
        "<leader>g" = "+Git"; # gg = lazygit
        "<leader>h" = "+Gitsigns";
        "<leader>l" = "+LSP";
        "<leader>o" = "+Octo";
        "<leader>q" = "+Quit";
        "<leader>s" = "+Search";
        "<leader>t" = "+Git Toggles"; # gitsigns blame/deleted toggles
        "<leader><tab>" = "+Tabs";
        "<leader>u" = "+UI";
        "<leader>w" = "+Windows"; # group header; children are the w* maps
      };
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
      # Follow the active buffer's git repo (replaces LazyVim's rooter /
      # auto-chdir behavior): Neovim is often started in a parent folder
      # holding several repos, and cwd-based tooling (octo, fzf-lua git
      # pickers, toggleterm) must infer the repo of the current buffer, not
      # the startup dir.  :cd to the buffer's git toplevel on buffer entry;
      # results cached per directory; terminal/no-file buffers are ignored
      # so the lazygit float never yanks cwd.
      buffer-git-root = dag.entryAfter [ "pluginConfigs" ] ''
        local cache = {}
        vim.api.nvim_create_autocmd({ "BufEnter", "BufWinEnter" }, {
          desc = "cd to the active buffer's git root",
          callback = function()
            local file = vim.api.nvim_buf_get_name(0)
            if file == "" or vim.bo.buftype ~= "" or vim.fn.filereadable(file) ~= 1 then
              return
            end
            local dir = vim.fn.fnamemodify(file, ":p:h")
            local root = cache[dir]
            if root == nil then
              local out = vim.fn.system({ "git", "-C", dir, "rev-parse", "--show-toplevel" })
              root = (vim.v.shell_error == 0 and vim.fn.trim(out) ~= "") and vim.fn.trim(out) or false
              cache[dir] = root
            end
            if root and root ~= vim.fn.getcwd() then
              vim.cmd.cd(vim.fn.fnameescape(root))
            end
          end,
        })
      '';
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

      # Snacks toggle family — LazyVim's <leader>u* rows. Snacks.toggle:map()
      # registers via vim.keymap.set with its own desc, so every toggle shows
      # up in which-key with no extra registration.
      snacks-toggles = dag.entryAfter [ "pluginConfigs" ] ''
        local ok, Snacks = pcall(require, "snacks")
        if not ok then return end
        Snacks.toggle.option("wrap", { name = "Wrap" }):map("<leader>uw")
        Snacks.toggle.option("spell", { name = "Spelling" }):map("<leader>us")
        Snacks.toggle.option("relativenumber", { name = "Relative Number" }):map("<leader>uL")
        Snacks.toggle.line_number():map("<leader>ul")
        Snacks.toggle.diagnostics():map("<leader>ud")
        Snacks.toggle.treesitter():map("<leader>uT")
        Snacks.toggle.option("background", { off = "light", on = "dark", name = "Dark Background" }):map("<leader>ub")
        Snacks.toggle.dim():map("<leader>uD")
        Snacks.toggle.animate():map("<leader>ua")
        Snacks.toggle.indent():map("<leader>ug")
        Snacks.toggle.scroll():map("<leader>uS")
        if vim.lsp.inlay_hint then
          Snacks.toggle.inlay_hints():map("<leader>uh")
        end
      '';

      # Conform runtime rewrite, ported from the LazyVim opts function.
      # Replace the bare "prettier" entries produced by the language modules
      # with a flat { "prettierd", "prettier" } chain (daemon first: no node
      # startup per save), marking the list with stop_after_first so only the
      # first available formatter runs.  (Conform removed the old nested {}
      # fallback syntax; stop_after_first is its replacement.)  The prettierd
      # condition (config below) keeps prettier(d) out of biome projects,
      # replacing the old vim.g.lazyvim_prettier_needs_config gate.  Runs
      # after conform's lazy setup (lz.n registers its User LazyFile hook
      # before pluginConfigs) and on VimEnter as a safety net; idempotent, so
      # repeat fires are free.
      conform-extras = dag.entryAfter [ "pluginConfigs" ] ''
        local function prettier_chains()
          local ok, conform = pcall(require, "conform")
          if not ok then return end
          for _, list in pairs(conform.formatters_by_ft) do
            local rewrote = false
            for i = #list, 1, -1 do
              if list[i] == "prettier" then
                rewrote = true
                table.insert(list, i, "prettierd")
              end
            end
            if rewrote then
              list.stop_after_first = true
            end
          end
        end

        vim.api.nvim_create_autocmd("User", {
          pattern = "LazyFile",
          callback = prettier_chains,
          desc = "conform: prettier -> prettierd-first chains (stop_after_first)",
        })
        vim.api.nvim_create_autocmd("VimEnter", {
          callback = prettier_chains,
          desc = "conform: fallback chains safety net (no LazyFile fired)",
        })
      '';

      # LazyVim's which-key buffer list: <leader>b shows open buffers
      which-key-buffers = dag.entryAfter [ "pluginConfigs" ] ''
        local ok, wk = pcall(require, "which-key")
          if not ok then return end
          wk.add({
          { "<leader>b", group = "Buffers", expand = function()
            return require("which-key.extras").expand.buf()
          end},
          })
      '';
    };

    # Conform: formatter definitions + per-filetype chains that need
    # fallback semantics.  Ported from the LazyVim opts function:
    #  - templ formatter pin
    #  - sqlfluff: conform's built-in requires a .sqlfluff/pyproject.toml
    #    root file; the binary comes from the wrapper, so relax that and pin
    #    the dialect.
    #  - prettierd daemon first (no node startup per save), gated on a
    #    discoverable prettier config so it never fights biome-check in
    #    biome projects (this replaces vim.g.lazyvim_prettier_needs_config).
    #  - the prettierd -> prettier fallback chain is rewritten at runtime in
    #    luaConfigRC.conform-extras (flat list + stop_after_first, since
    #    conform removed the nested {} syntax): formatters_by_ft merges
    #    language-module definitions in a way where neither mkForce nor a
    #    raised override priority wins per-key, so the rewrite happens on the
    #    live conform table after setup instead.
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
        theme = name: package: {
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
