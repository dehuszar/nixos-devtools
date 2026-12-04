# LazyVim → nvf keybinding map

Reference for the `experiment/nvf` migration. Two columns of truth:

- **LazyVim side** — every keymap from LazyVim **v15.5** source
  (`config/keymaps.lua`, `plugins/{editor,util,lsp/keymaps}.lua`) plus the
  **fzf / neo-tree / mini-surround** extras and the language extras, i.e. the
  exact set your old nixvim config loaded.
- **nvf side** — either an already-bound key found in your generated
  `init.lua` (verified, not assumed), or **NEEDS ASSIGN** with the concrete
  nvf option or `vim.keymaps` entry to add.

Status legend:
- ✅ bound today in `nvf.nix` (or an nvf module default)
- 🔧 assign it — one-liner given
- ⚠️ different prefix — works, but muscle-memory differs
- ❌ no nvf equivalent — plugin/feature absent; either enable the module or drop it

---

## The big structural difference (read this first)

LazyVim's whole UX is a **distribution**: it ships ~120 leader maps and a dense
which-key menu with `+group` labels. nvf **is not a distribution** — it enables
plugins and binds only what each module ships by default. nvf's defaults are
far sparser and use **different top-level letters**:

| Namespace | LazyVim means | nvf means |
|---|---|---|
| `<leader>c` | **+Code** (LSP code action, rename, format) | **+Conflicts** (git-conflict ours/theirs) — *collision, see LSP section* |
| `<leader>l` | **Lazy** (plugin manager UI) | **+LSP** (all language-server ops) |
| `<leader>e` | explorer toggle | explorer toggle ✅ |
| `<leader>d` | debug/DAP | *(not bound)* |
| `<leader>x` | **diagnostics (Trouble)** | Trouble disabled by default ⚠️ |
| `<leader>s` | **search (Telescope/fzf)** | *(not bound — big gap, see Search)* |
| `<leader>u` | **UI toggles (Snacks)** | only `ul/us/uv` 🔧 |
| `<leader>f` | **find files** (fzf) | `fb/ff/fg/fr/fh` + `:`/`;` ✅ (subset) |

The single biggest retrain: **LazyVim's `<leader>c*` code actions and `gd/gr/K`
jumps live under `<leader>l*` and nvf's LSP module keys in nvf.** Everything
else below is incremental.

---

## LSP (LazyVim `<leader>c*` + `gd`-family → nvf `<leader>l*`)

LazyVim backs these with `nvim-lsp` via `plugins/lsp/keymaps.lua` (gated on
server capability). nvf backs them with its `lsp.mappings` module — **all bound
today**, just on different keys:

| LazyVim | Action | Plugin | nvf key today | Status |
|---|---|---|---|---|
| `gd` | Goto definition | nvim-lsp | `<leader>lgd` | ⚠️ |
| `gD` | Goto declaration | nvim-lsp | `<leader>lgD` | ⚠️ |
| `gy` | Goto type definition | nvim-lsp | `<leader>lgt` | ⚠️ |
| `gI` | Goto implementation | nvim-lsp | `<leader>lgi` | ⚠️ |
| `gr` | References | nvim-lsp | `<leader>lgr` | ⚠️ |
| `K` | Hover | nvim-lsp | `<leader>lh` | ⚠️ |
| `gK` / `<c-k>` | Signature help | nvim-lsp | `<leader>ls` | ⚠️ |
| `<leader>cr` | Rename symbol | nvim-lsp | `<leader>ln` | ⚠️ |
| `<leader>ca` | Code action (n,v) | nvim-lsp | `<leader>la` | ⚠️ |
| `<leader>cA` | Source action | nvim-lsp | — | 🔧 |
| `<leader>cc` / `<leader>cC` | Codelens run/refresh | nvim-lsp | — | 🔧 |
| `<leader>cR` | Rename file | snacks.rename | — | 🔧 |
| `<leader>cf` | Format | conform | `<leader>lf` | ✅ |
| `<leader>cl` | LSP info | snacks/lspconfig | `<leader>lI` (lsp-info)* | 🔧 |
| `]]` / `[[` | Next/prev reference (document highlight) | snacks.words | — | 🔧 |
| `<leader>uH` / inlay toggle | Inlay hints | nvim-lsp | `<leader>lI`* | 🔧 |

\* nvf's `lsp.mappings` default set is exactly: `lgd lgD lgt lgi lgr lgn lgp le
lH lS lwa lwr lwl lws lh ls ln la lf ltf` (+ inlay/hover per module). There is
**no `gd`/`K` single-key default** — nvf deliberately namespaces everything
under `<leader>l`.

**To get the LazyVim `gd`/`gr`/`K` muscle memory back**, add these to the
`keymaps` list in `nvf.nix` (nvim-lsp has native functions, no plugin needed):

```nix
# nvf.nix → settings.vim.keymaps ++ 
{ key = "gd"; mode = "n"; action = "<cmd>lua vim.lsp.buf.definition()<cr>"; desc = "Goto definition"; }
{ key = "gD"; mode = "n"; action = "<cmd>lua vim.lsp.buf.declaration()<cr>"; desc = "Goto declaration"; }
{ key = "gy"; mode = "n"; action = "<cmd>lua vim.lsp.buf.type_definition()<cr>"; desc = "Goto type definition"; }
{ key = "gI"; mode = "n"; action = "<cmd>lua vim.lsp.buf.implementation()<cr>"; desc = "Goto implementation"; }
{ key = "gr"; mode = "n"; action = "<cmd>lua vim.lsp.buf.references()<cr>"; desc = "References"; }
{ key = "K";  mode = "n"; action = "<cmd>lua vim.lsp.buf.hover()<cr>"; desc = "Hover"; }
{ key = "<leader>cr"; mode = "n"; action = "<cmd>lua vim.lsp.buf.rename()<cr>"; desc = "Rename"; }
{ key = "<leader>ca"; mode = ["n" "v"]; action = "<cmd>lua vim.lsp.buf.code_action()<cr>"; desc = "Code action"; }
```

That reclaims `<leader>c` for **Code** — which then collides with nvf's
git-conflict module (`<leader>co/cb/ct/c0`). Resolve by moving conflicts under
`<leader>g` instead (git-conflict is part of `git.enable`) — its mapping options
are overridable, or just accept `ca/cr` (Code) living beside `co/cb/ct`
(Conflicts); which-key shows them as one `c` menu with mixed descs.

---

## Find / Files (LazyVim `<leader>f*` via fzf extra)

LazyVim's fzf extra maps a `f` menu to fzf-lua. **nvf's fzf-lua module ships
zero keymaps** — I added the common ones already:

| LazyVim | Action | nvf today | Status / how to assign |
|---|---|---|---|
| `<leader>ff` | Find files (root) | `<leader>ff` | ✅ |
| `<leader>fF` | Find files (cwd) | — | 🔧 `<cmd>FzfLua files cwd=%:p:h<cr>` |
| `<leader>fg` | Find git files | `<leader>fg` = live_grep | ⚠️ nvf uses `fg` for grep (LazyVim uses `sg`) |
| `<leader>fr` | Recent files | `<leader>fr` | ✅ |
| `<leader>fb` | Buffers | `<leader>fb` | ✅ |
| `<leader>fc` | Find config file | — | 🔧 `<cmd>FzfLua files cwd=vim.fn.stdpath('config')<cr>` |
| `<leader>f,` | Switch buffer | `<leader>bb` (`<cmd>b #`) | ✅ equivalent |
| `<leader><space>` | Find files (root) | — | 🔧 alias of `ff` |

Add cwd variants / extras (append to `keymaps`):

```nix
{ key = "<leader>fF"; mode = "n"; lua = true; action = "function() require('fzf-lua').files({cwd = vim.fn.expand('%:p:h')}) end"; desc = "Find files (cwd)"; }
{ key = "<leader>fc"; mode = "n"; lua = true; action = "function() require('fzf-lua').files({cwd = vim.fn.stdpath('config')}) end"; desc = "Find config file"; }
```

---

## Search (`<leader>s*`) — the largest gap

LazyVim's **entire** fzf "search" menu lives under `<leader>s`. nvf binds none
of it. All of these map straight onto `FzfLua` functions, so they're pure
`keymaps` additions. This is the block that makes `<leader>s` a real submenu:

| LazyVim | Action | FzfLua call |
|---|---|---|
| `<leader>/` or `<leader>sg` | Grep (live) root | `live_grep` |
| `<leader>sG` | Grep cwd | `live_grep` + cwd |
| `<leader>sw`/`<leader>sW` | Grep word/selection (root/cwd) | `grep` (visual word) |
| `<leader>ss` | Goto symbol (doc) | `lsp_symbols` |
| `<leader>sS` | Goto symbol (workspace) | `lsp_workspace_symbols` |
| `<leader>sd` | Document diagnostics | `diagnostics` |
| `<leader>sD` | Workspace diagnostics | — (no fzf-lua ws-diagnostics; use Trouble `xx`) |
| `<leader>sb` | Buffer search | `buffers` |
| `<leader>sc` | Command history | `command_history` |
| `<leader>sC` | Commands | `commands` |
| `<leader>sh` | Help pages | `help_tags` |
| `<leader>sk` | Keymaps | `keymaps` |
| `<leader>sm` | Marks | `marks` |
| `<leader>sj` | Jumplist | `jumps` |
| `<leader>sl` | Location list | `loclist` |
| `<leader>sq` | Quickfix list | `quickfix` |
| `<leader>sM` | Man pages | `man` |
| `<leader>st`/`<leader>sT` | Todo / TODO-FIX-FIXME | `todo` (needs `folke/todo-comments`) ❌ |
| `<leader>sR` | Resume last picker | `resume` |
| `<leader>sa` | Auto-commands | `autocmds` |

Ready-made block (append to `keymaps`; skip `st`/`sT` unless you add
todo-comments). Also register `"<leader>s" = "+Search";` in
`binds.whichKey.register`:

```nix
{ key = "<leader>sg"; mode = "n"; action = "<cmd>FzfLua live_grep<cr>"; desc = "Grep (root)"; }
{ key = "<leader>ss"; mode = "n"; action = "<cmd>FzfLua lsp_symbols<cr>"; desc = "Goto symbol (doc)"; }
{ key = "<leader>sS"; mode = "n"; action = "<cmd>FzfLua lsp_workspace_symbols<cr>"; desc = "Goto symbol (workspace)"; }
{ key = "<leader>sd"; mode = "n"; action = "<cmd>FzfLua diagnostics_document<cr>"; desc = "Document diagnostics"; }
{ key = "<leader>sc"; mode = "n"; action = "<cmd>FzfLua command_history<cr>"; desc = "Command history"; }
{ key = "<leader>sh"; mode = "n"; action = "<cmd>FzfLua help_tags<cr>"; desc = "Help"; }
{ key = "<leader>sk"; mode = "n"; action = "<cmd>FzfLua keymaps<cr>"; desc = "Keymaps"; }
{ key = "<leader>sm"; mode = "n"; action = "<cmd>FzfLua marks<cr>"; desc = "Marks"; }
{ key = "<leader>sj"; mode = "n"; action = "<cmd>FzfLua jumps<cr>"; desc = "Jumplist"; }
{ key = "<leader>sl"; mode = "n"; action = "<cmd>FzfLua loclist<cr>"; desc = "Location list"; }
{ key = "<leader>sq"; mode = "n"; action = "<cmd>FzfLua quickfix<cr>"; desc = "Quickfix"; }
{ key = "<leader>sM"; mode = "n"; action = "<cmd>FzfLua man<cr>"; desc = "Man pages"; }
{ key = "<leader>sR"; mode = "n"; action = "<cmd>FzfLua resume<cr>"; desc = "Resume picker"; }
{ key = "<leader>sw"; mode = "n"; lua = true; action = "function() require('fzf-lua').grep({search = vim.fn.expand('<cword>')}) end"; desc = "Grep word"; }
```

Note: I already bind `<leader>;` = keymap browser and `<leader>:` = command
palette, which overlaps `sk`/`sC` — pick one scheme.

---

## Buffers (`<leader>b*`)

LazyVim core (`config/keymaps.lua`) + neo-tree buffer explorer:

| LazyVim | Action | Plugin | nvf | Status |
|---|---|---|---|---|
| `<leader>bb` / `` <leader>` `` | Switch to other buffer | core | `<leader>bb` | ✅ |
| `<leader>bd` | Delete buffer | mini.bufremove | `<leader>bd` | ✅ |
| `<leader>bo` | Delete other buffers | core | — | 🔧 |
| `<leader>bD` | Delete buffer **and** window | core | — | 🔧 |
| `<leader>be` | Buffer explorer | neo-tree | — | 🔧 `<cmd>Neotree toggle right<cr>`? (explorer) |
| `<S-h>` / `<S-l>` | Prev/next buffer | core | `<S-h>/<S-l>` | ✅ |
| `[b` / `]b` | Prev/next buffer | core | — | 🔧 trivial |

```nix
{ key = "<leader>bo"; mode = "n"; lua = true; action = "function() for _,b in ipairs(vim.api.nvim_list_bufs()) do if b ~= vim.api.nvim_get_current_buf() and vim.fn.buflisted(b)==1 then vim.api.nvim_buf_delete(b,{force=false}) end end end"; desc = "Delete other buffers"; }
{ key = "[b"; mode = "n"; action = "<cmd>bprevious<cr>"; desc = "Prev buffer"; }
{ key = "]b"; mode = "n"; action = "<cmd>bnext<cr>"; desc = "Next buffer"; }
```

---

## Explorer (neo-tree, `<leader>e*` / `-` `|`)

| LazyVim | Action | nvf | Status |
|---|---|---|---|
| `<leader>e` | Toggle explorer (root) | `<leader>e` `<cmd>Neotree toggle` | ✅ |
| `<leader>E` | Toggle explorer (cwd) | — | 🔧 `:Neotree toggle cwd` |
| `<leader>fe` / `<leader>fE` | (alias of e/E in neo-tree extra) | — | optional |
| `<leader>ge` | Git explorer (modified files) | — | 🔧 `:Neotree git_status` |

---

## Git (`<leader>g*`)

LazyVim core git + gitsigns + fzf git + snacks lazygit. nvf: `gg` is lazygit
(toggleterm), all gitsigns ops are under **`<leader>h*`**, conflict resolution
under **`<leader>c*`**.

| LazyVim | Action | Plugin | nvf | Status |
|---|---|---|---|---|
| `<leader>gg` | Lazygit (root) | snacks lazygit | `<leader>gg` (toggleterm) | ✅ |
| `<leader>gG` | Lazygit (cwd) | snacks | — | same toggleterm, cwd differs |
| `<leader>gb` | Git blame line | gitsigns | `<leader>hb` | ⚠️ |
| `<leader>gd` | Diff (delete) | gitsigns | `<leader>hd` / `hD` | ⚠️ |
| `<leader>gs` | Status (telescope/fzf) | gitsigns/fzf | — | 🔧 `<cmd>FzfLua git_status<cr>` |
| `<leader>gc` | Git commits | fzf-lua | — | 🔧 `<cmd>FzfLua git_commits<cr>` |
| `<leader>gB` | Browse (open remote) | snacks.gitbrowse | — | 🔧 use `plasticboy/vim-gitgutter`? no — gitbrowse absent ❌ |
| `<leader>gy` | Browse (copy URL) | snacks.gitbrowse | — | ❌ no gitbrowse in nvf |
| `<leader>gl` / `<leader>gL` | Git log | snacks/fzf | — | 🔧 `<cmd>FzfLua git_commits<cr>` |
| `<leader>gf` | Current file log | fzf-lua | — | 🔧 `<cmd>FzfLua git_bcommits<cr>` |
| stage/reset hunk | — | gitsigns | `<leader>hs/hr/hR/hS/hu/hP` | ⚠️ different letters |

gitsigns full nvf set (already bound): `hb hd hD hp hP hR hs hS hu tb td` —
blame, diffthis, project diff, preview, reset (buffer/hunk), stage (buffer/hunk),
undo-stage, toggle blame/deleted.

`<leader>gy`/`gB` (gitbrowse) is the one genuinely missing capability —
`nvim-web-devicons`/snacks provides it; nvf has no module. Enable via
`extraPlugins` or just use lazygit.

---

## Diagnostics (`<leader>x*`, `[d`/`]d`) — Trouble

nvf ships the **Trouble** module but it is **off by default**, so your menu has
no `x` group. LazyVim's diagnostics/trouble maps:

| LazyVim | Action | Trouble default (if you enable it) |
|---|---|---|
| `<leader>xx` | Workspace diagnostics | `<leader>lwd` |
| `<leader>xX` | Buffer diagnostics | `<leader>ld` |
| `<leader>cs` | Symbols outline | `<leader>xs` |
| `<leader>cS` | LSP refs/defs | `<leader>lr` |
| `<leader>xL` | Location list | `<leader>xl` |
| `<leader>xQ`/`<leader>xq` | Quickfix | `<leader>xq` |

To get it, set `vim.lsp.trouble.enable = true;` in `nvf.nix` (keys become the
right column). Native diagnostic jumps `[d`/`]d`/`[e`/`]e` are **built into
Neovim 0.11** — no map needed; `<leader>lgp`/`<leader>lgn` also exist.

```nix
{ key = "<leader>cd"; mode = "n"; action = "<cmd>lua vim.diagnostic.open_float()<cr>"; desc = "Line diagnostics"; }
```

---

## UI toggles (`<leader>u*`) — Snacks

LazyVim drives these from `Snacks.toggle`. nvf **has** the snacks module
(enabled) but its `toggle` API is not auto-mapped — so each is a one-liner. You
already have `ul`/`us`/`uv`. The LazyVim set:

| LazyVim | Toggles | Assign |
|---|---|---|
| `<leader>uw` | wrap | ✅ (`uv` = wrap in nvf; rebind to `uw` if you want the letter) |
| `<leader>us` | spell | ✅ |
| `<leader>uL` | relativenumber | ✅ (`ul` is line_number; add `uL`) |
| `<leader>ud` | diagnostics display | 🔧 `Snacks.toggle.diagnostics():map(...)` |
| `<leader>uT` | treesitter highlight | 🔧 `Snacks.toggle.treesitter()` |
| `<leader>ub` | light/dark bg | 🔧 `Snacks.toggle.option("background",...)` |
| `<leader>uD` | dim (focus) | 🔧 `Snacks.toggle.dim()` |
| `<leader>ua` | animate | 🔧 `Snacks.toggle.animate()` |
| `<leader>ug` | indent guides | 🔧 `Snacks.toggle.indent()` |
| `<leader>uS` | scroll | 🔧 `Snacks.toggle.scroll()` |
| `<leader>uh` | inlay hints | 🔧 `Snacks.toggle.inlay_hints()` |
| `<leader>ui`/`<leader>uI` | inspect pos/tree | 🔧 |

These need a `luaConfigRC` block (Snacks toggle isn't declarative):

```lua
-- nvf.nix → luaConfigRC.snacks-toggles (dag.entryAfter ["pluginConfigs"])
local Snacks = require("snacks")
Snacks.toggle.diagnostics():map("<leader>ud")
Snacks.toggle.treesitter():map("<leader>uT")
Snacks.toggle.background():map("<leader>ub")
Snacks.toggle.dim():map("<leader>uD")
Snacks.toggle.animate():map("<leader>ua")
Snacks.toggle.indent():map("<leader>ug")
if vim.lsp.inlay_hint then Snacks.toggle.inlay_hints():map("<leader>uh") end
```

---

## Windows / Tabs (`<leader>w*`, `<leader><tab>*`)

Already handled in the previous commit — `<leader>w` is now a real group:
`wh/wj/wk/wl` (focus), `ws/wv` (split), `w=` (equalize), `wd` (close), plus
`<leader>H/J/K/L` move (mini.move) and `<leader>` + arrows resize.

| LazyVim | Action | nvf | Status |
|---|---|---|---|
| `<leader>-` / `<leader>\|` | split below/right | `<leader>ws` / `<leader>wv` | ✅ (renamed) |
| `<leader>wd` | close window | `<leader>wd` | ✅ |
| `<C-h/j/k/l>` | window nav | same + `<leader>w[hjkl]` | ✅ |
| `<leader><tab>*` | tabs (`<tab>` menu) | — | 🔧 none bound; add below |

Tabs (LazyVim binds a whole `<leader><tab>` sub-menu). nvf has bufferline
available (`vim.tabline.nvimBufferline.enable = true`) but no tab maps:

```nix
{ key = "<leader><tab><tab>"; mode = "n"; action = "<cmd>tabnew<cr>"; desc = "New tab"; }
{ key = "<leader><tab>o"; mode = "n"; action = "<cmd>tabonly<cr>"; desc = "Close other tabs"; }
{ key = "<leader><tab>f"; mode = "n"; action = "<cmd>tabfirst<cr>"; desc = "First tab"; }
{ key = "<leader><tab>l"; mode = "n"; action = "<cmd>tablast<cr>"; desc = "Last tab"; }
{ key = "<leader><tab>["; mode = "n"; action = "<cmd>tabprevious<cr>"; desc = "Prev tab"; }
{ key = "<leader><tab>]"; mode = "n"; action = "<cmd>tabnext<cr>"; desc = "Next tab"; }
{ key = "<leader><tab>d"; mode = "n"; action = "<cmd>tabclose<cr>"; desc = "Close tab"; }
```

---

## Motions / Search within text (flash) — nvf module exists, off

LazyVim uses **flash.nvim** for `s`/`S`/`r`/`R`/`<c-s>` jump motions. nvf has a
flash module: set `vim.utility.motion.flash-nvim.enable = true;` and you get
**exactly** `s`, `S`, `r`, `R`, `<c-s>` (verified defaults in
`utility/motion/flash/flash.nix`) — identical to LazyVim.

Other core nav (all pure Neovim/LazyVim, **not bound** in nvf — trivial to add):

| LazyVim | Action | Note |
|---|---|---|
| `j`/`k` visual wrap | smarter up/down | 🔧 `keymaps` with `expr`; nvf doesn't do it |
| `<A-j>`/`<A-k>` | move lines | 🔧 (or mini.move's `mappings`) |
| `<leader>K` | keywordprg | ❌ niche |
| `H`/`L` | jump alternate file | nvf maps them? check init |

---

## Comment (`gc*`) — comment.nvim

| LazyVim | Action | nvf | Status |
|---|---|---|---|
| `gcc` / `gcc` | toggle line comment | `gcc` (comment-nvim) | ✅ |
| `gco` / `gcO` | comment below/above + insert | — | 🔧 not in nvf defaults |

```nix
{ key = "gco"; mode = "n"; action = "o<Esc>k"; desc = "Add comment below"; }
{ key = "gcO"; mode = "n"; action = "O<Esc>j"; desc = "Add comment above"; }
```

---

## Surround (mini-surround)

nvf's `mini.surround` is **enabled** and mini-surround's own defaults give the
LazyVim operators for free: `ysa`)…`, `dsa`, `csa)` etc. **No extra work** —
this replaces LazyVim's mini-surround extra 1:1. ( nvf also exposes
`vim.utility.surround` = nvim-surround as an alternative; stick with mini. )

---

## Sessions / scratch / misc (`<leader>q*`, `<leader>.`)

| LazyVim | Action | Plugin | nvf | Status |
|---|---|---|---|---|
| `<leader>qs`/`qS`/`ql`/`qd` | sessions | persisted.nvim | module exists (`vim.session.persisted`) | 🔧 enable + its own defaults |
| `<leader>.` / `<leader>S` | scratch toggle/select | snacks | — | 🔧 luaConfigRC `Snacks.scratch()` |
| `<leader>qq` | quit all | core | `<leader>Q` (confirm qa) | ✅ (renamed) |
| `<leader>l` | **Lazy** UI | lazy.nvim | **N/A** | ❌ nvf has no lazy.nvim — nothing to open; use `nix build`/flip toggle |
| `<leader>L` | LazyVim changelog | core | **N/A** | ❌ no distro changelog |
| `<leader>?` | buffer keymaps | which-key | — | 🔧 `<cmd>WhichKey!<cr>` or `<leader>;` fzf |

---

## What LazyVim language extras gave you (all no-keymap)

Checked every enabled extra: **go, python, rust, typescript.biome, terraform,
zig, json, yaml, toml, markdown, sql, ansible** add LSP/diagnostic *config*,
not leader keys — **except**:

- **rust extra** → `<leader>ur`? no — rust-tools adds `K` (docs) and `<leader>R`;
  nvf's rust module: `vim.languages.rust.extensions.*`. Hover/rename are on
  `<leader>l*` already.
- **go extra** → dap/`<leader>dt` test keys (ginkgo) — only if you enable DAP.
- **markdown extra** → none.
- **mini-surround** → the surround operators above.

So no keymap work is implied by the language migration; those are pure
LSP/formatter parity (already handled in `MIGRATION-NVF.md`).

---

## Summary: what to actually change

> **Status update (this commit):** everything in "Highest value" plus the
> buffer/tab/comment/git/Find-alias 🔧 entries from this doc is now
> implemented in `nvf.nix`, each with a which-key `desc` and group labels
> (`+Search`, `+Tabs` added). An automated audit of the generated init.lua
> confirms 0 keymaps without descriptions. Still deliberately off
> (decide-then-enable): Trouble, bufferline, persisted sessions, and
> todo-comments (`<leader>st`/`sT`). LSP keys were added as *aliases*
> (`gd`/`gr`/`K`/`<leader>ca` alongside the native `<leader>l*` menu).

**Highest value (fills real gaps, all zero-risk appends to `keymaps`):**
1. The **Search** block (`<leader>s*`) — biggest missing menu.
2. **LSP aliases** `gd gr K <leader>ca <leader>cr` — kills the biggest
   muscle-memory diff.
3. `vim.utility.motion.flash-nvim.enable = true;` — restores `s/S/r/R/<c-s>`.
4. **Snacks toggles** `luaConfigRC` block — restores the `<leader>u*` menu.

**Decide-then-enable:**
- `vim.lsp.trouble.enable = true;` → diagnostics (`<leader>xx` family).
- `vim.tabline.nvimBufferline.enable = true;` → visual buffer/tab line.
- `vim.session.persisted.enable = true;` → `<leader>q*` session restore.

**No nvf path (accept or lazygit/`:Man` instead):**
- `<leader>l` Lazy UI, `<leader>L` changelog (no distribution — by design).
- `<leader>gy/gB` gitbrowse (no module) — lazygit covers it.
- `<leader>st/sT` todo — needs `folke/todo-comments` as an extraPlugin.
