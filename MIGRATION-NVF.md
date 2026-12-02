# nvf migration — review notes (nixvim + LazyVim → nvf)

Branch: `experiment/nvf`. Toggle: `devtools.editor = "nixvim" | "nvf"` in the
consumer of `homeManagerModules.dev` (default: `"nixvim"`, current behavior
byte-for-byte). The nvf config lives in [`nvf.nix`](./nvf.nix).

Verified: both toggle values evaluate (`homeConfigurations.*.activationPackage`),
the generated `init.lua` (~2,000 lines of Lua) passes a syntax check, and every
LSP server, formatter chain, theme plugin and keymap described below was read
off the generated config, not assumed.

## What replaced what

| LazyVim piece | nvf piece |
|---|---|
| mason (disabled) | n/a — nvf ships no mason |
| extras: fzf / neo-tree / mini-surround / prettier | `fzf-lua` / `filetree.neo-tree` / `mini.surround` / conform + `languages.*.format` |
| lang extras (go, python, rust, ts, json, yaml, toml, md, sql, zig, terraform, hcl, lua, nix, bash) | `languages.<lang>` modules, with parity pins: go→gofumpt, nix→nixfmt, hcl/terraform→terraform-ls (nvf defaults tofu-ls), hcl→hclfmt, ts→ts_ls + biome-check/prettier chain |
| blink.cmp, lualine, gitsigns, nvim-lint, autopairs, comment.nvim, which-key, indent-blankline (core/extras) | matching nvf modules; lint = `enableExtraDiagnostics` (golangci-lint, statix+deadnix, markdownlint-cli2 — exactly today's set) |
| lazygit `<leader>gg` | `terminal.toggleterm.lazygit` — same key, same binary experience |
| templ (LSP/fmt/ts/ft) | `lsp.servers.templ` override + conform `templ` + treesitter grammar + `filetype.extension.templ` |
| wallust-first / everforest-fallback + transparency | `luaConfigRC.wallust-theme` — wallust still owns the colorscheme at runtime; zero flake rebuilds on theme change |
| snacks dashboard custom buttons | **alpha** (decision Q3) — button grid is nvf's alpha default |
| 11-theme hot-swap list, datastar.nvim | `extraPlugins` (nixpkgs where packaged; 4 built from new flake inputs: datastar.nvim, neanias/everforest-nvim, flexoki, matteblack) |
| conform prettierd→prettier + biome gate | `setupOpts.formatters.prettierd.condition` + runtime chain rewrite (`luaConfigRC.conform-extras`); `vim.g.lazyvim_prettier_needs_config` is gone, the gate itself is preserved |

## Deliberate deltas (reviewed in the grilling session)

- **Dropped**: ansiblels + ansible-lint (no nvf module; add via
  `lsp.servers.ansiblels` if ever needed), biome-as-LSP diagnostics, the
  snacks custom dashboard preset, lazy.nvim lockfile/checker/performance
  tuning (no runtime lazy installer in nvf — everything store-built).
- **Added**: nvf's `typescript-language-server` (today ts_ls was off due to a
  nixpkgs pnpmDeps hash break; nvf's own nixpkgs resolves it), octo.nvim
  (walkthrough pending), alpha dashboard.
- **Changed default**: python LSP is **basedpyright** (nvf default; approved),
  go formatting still conform-gofumpt with gopls for imports.

## Keymap parity status

nvf module defaults are LazyVim-shaped in the places that matter
(`<leader>gg` lazygit, `<leader>e`/`gs` git, LSP maps under `<leader>l`,
formatting on save). Known deviations to eyeball during burn-in:

- Dashboard keys (`f`/`n`/`g`/`r`/`c`/`s`/`p`/`x`/`l`/`q`) → alpha's defaults.
- `<leader>u*` UI toggles and `<leader>sb`-style snack pickers: nvf binds via
  its own `mappings`/which-key labels, not LazyVim's; dump with
  `:map <leader>` in both configs and diff if anything feels off.
- `<leader>ff` etc. route to fzf-lua (as today via the fzf extra).

To generate your own diff during burn-in:
`:redir @a | silent map <leader> | redir END` then `:put a` in both editors.

## Trying it

1. In your system config, set `devtools.editor = "nvf";` for your user.
2. Rebuild/switch. First boot will be fast — no Lazy sync step exists.
3. Flip back with the same one-line change if anything burns.
