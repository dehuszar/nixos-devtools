# Adding a keymap in nvf — worked example

Companion to [KEYMAPS.md](./KEYMAPS.md). Everything here is the pattern you
repeat for every binding you re-register from LazyVim; the `<leader>s` Search
group is the example because it exercises both routes.

All edits happen in [`nvf.nix`](./nvf.nix) → `settings.vim`, on branch
`experiment/nvf` of `nix-flakes/nixos-devtools`.

---

## The two routes

**Route A — rebind a key an nvf module already provides.** Most nvf modules
expose their mappings as options (they're `mkMappingOption`s: plain strings,
`null` to unbind). You change the string; the module's `desc`, wiring, and
which-key registration come with it.

```nix
# nvf.nix → settings.vim
lsp.mappings = {
  goToDefinition = "gd";   # was <leader>lgd — now LazyVim's key
  listReferences   = "gr"; # was <leader>lgr
  hover            = "K";  # was <leader>lh
  codeAction       = "<leader>ca"; # was <leader>la
  renameSymbol     = "<leader>cr"; # was <leader>ln
};

# same pattern anywhere a module has .mappings.* — e.g. enable the viewers:
lsp.trouble.enable = true;   # gives <leader>ld/lwd/lr/xq/xl/xs by default
                             # (trouble.mappings.* rebinding works the same way)
utility.motion.flash-nvim.enable = true;  # gives s/S/r/R/<c-s>, exactly LazyVim's
```

Use this route whenever the feature exists behind a module — the binding, its
description, and its lazy-load trigger are maintained by nvf.

**Route B — author a new binding.** For anything nvf has no module-level map
for (the whole `<leader>s` menu, `gco`, tab maps, ...): append to the
`keymaps` list you already have, then register the group label.

---

## Route B, step by step: the `<leader>s` Search menu

### 1. Add the mappings

In `nvf.nix`, inside `settings.vim.keymaps = [ ... ]`, append entries. The
fields (verified against nvf's `mapType`): `key`, `mode` (string or list),
`action`, `desc`. **`desc` is what which-key displays — never omit it** (an
undesc'd map exists but renders as a blank row).

```nix
      # +Search — the fzf-lua menu LazyVim had under <leader>s
      { key = "<leader>sg"; mode = "n"; action = "<cmd>FzfLua live_grep<cr>"; desc = "Grep (root)"; }
      { key = "<leader>ss"; mode = "n"; action = "<cmd>FzfLua lsp_symbols<cr>"; desc = "Goto symbol (doc)"; }
      { key = "<leader>sS"; mode = "n"; action = "<cmd>FzfLua lsp_workspace_symbols<cr>"; desc = "Goto symbol (workspace)"; }
      { key = "<leader>sd"; mode = "n"; action = "<cmd>FzfLua diagnostics_document<cr>"; desc = "Document diagnostics"; }
      { key = "<leader>sc"; mode = "n"; action = "<cmd>FzfLua command_history<cr>"; desc = "Command history"; }
      { key = "<leader>sm"; mode = "n"; action = "<cmd>FzfLua marks<cr>"; desc = "Marks"; }
      { key = "<leader>sj"; mode = "n"; action = "<cmd>FzfLua jumps<cr>"; desc = "Jumplist"; }
      { key = "<leader>sR"; mode = "n"; action = "<cmd>FzfLua resume<cr>"; desc = "Resume picker"; }
```

Gotchas already paid for once (see commit d45b2d9 messages):

- **`lua = true` means the action is injected *raw*** into
  `vim.keymap.set` — it must be a `function() ... end` expression (or an
  inline Lua term), not a statement, or it executes at startup. For one-liners
  like the visual-word grep:

  ```nix
  { key = "<leader>sw"; mode = "n"; lua = true;
    action = "function() require('fzf-lua').grep({ search = vim.fn.expand('<cword>') }) end";
    desc = "Grep word (root)"; }
  ```

- If `action` is a *string*, nvf emits it as a Lua string — that's why commands
  are written `"<cmd>FzfLua live_grep<cr>"`.
- Keys must not collide with a module-owned binding (check the generated init,
  step 4) or with a group *label* you registered elsewhere — a prefix that is
  both a real map and a group stalls the menu for `timeoutlen` (the `<leader>w`
  incident).

### 2. Make it show up in the leader menu

which-key menus are built from **bound keymaps**, never from labels alone:

- Any `vim.keymap.set(..., { desc = ... })` — yours or a module's — appears
  automatically in the `<leader>` popup. That's why step 1 alone already makes
  `<leader>s` unfoldable.
- `binds.whichKey.register` adds/renames the **group row**. Add it in
  `settings.vim.binds.whichKey.register`:

  ```nix
  binds.whichKey.register = {
    # ...existing labels...
    "<leader>s" = "+Search";
  };
  ```

  (Setting a label to `null` hides that row.)
- `options.timeoutlen = 500;` is already set — that's how long the leader waits
  before popping the menu.

Rule of thumb from the capital-`W` experiment: a register entry with no bound
children under it = an invisible prefix; children with no register entry = a
visible submenu with an auto-derived (usually ugly) title. You want both.

### 3. Rebuild

Your consumer (`nixos-config`) locks devtools as a `path:` input, and **locked
path inputs evaluate stale content until you update the lock** — this bit me
twice during the migration, so make it reflex:

```console
$ cd ~/nix/nix-flakes/nixos-devtools && git add -A && git commit -m "nvf: <leader>s search menu"
$ cd ~/nix/nixos-config
$ nix flake update nixos-devtools --impure   # re-resolve the path input
$ make switch                                # nixos-rebuild .#creation-station
```

(If you flip editors: `devtools.editor = "nvf";` is already set in your home
config; `"nixvim"` is the instant rollback.)

### 4. Verify — config layer (Nix was right)

New terminal:

```console
$ nvf-print-config | grep -n 'FzfLua live_grep'   # nvf ships a config printer
$ nvim -c 'verbose nmap <leader>sg' -c 'qa'       # shows WHERE the map comes from:
                                                  # should name your generated init.lua
```

### 5. Verify — menu layer (which-key was happy)

Open nvim and:

1. Press `<leader>s` — submenu should appear within 500 ms.
2. Press `<leader>` — a `s  +Search` row should be listed among the groups.
3. `:checkhealth which_key` — reports broken/ambiguous registrations.
4. `:WhichKey <leader>s` — explicit popup if you don't want to wait for timeout.

### 6. Triage when something doesn't appear

| Symptom | Cause | Fix |
|---|---|---|
| Key works, absent from menu | no `desc` on the map | add `desc` |
| `<leader>x` waits, then does a random action | map + group-label on same prefix | separate them (save→`<leader>s` pattern) |
| Group row missing, submenu opens | no register label | add to `binds.whichKey.register` |
| Whole prefix dead | label with no children | bind at least one `<prefix>...` map |
| New maps ignored | stale `path:` lock | `nix flake update nixos-devtools` |
| Map missing at all | eval/build failed silently | `nix log` on the nvf package; run `nvf-print-config` and grep |

---

## Applying it to the KEYMAPS.md list

| KEYMAPS.md item | Route | Where it goes in `nvf.nix` |
|---|---|---|
| LSP `gd/gr/K/ca/cr` aliases | **A** | `lsp.mappings.*` strings |
| Trouble diagnostics | A (enable) | `lsp.trouble.enable`, keys via `lsp.trouble.mappings.*` |
| Flash motions | A (enable) | `utility.motion.flash-nvim.enable` |
| Sessions | A (enable) | `session.persisted.enable` |
| `<leader>s*` search menu | **B** | `keymaps[]` + one `register` label |
| Tabs (`<leader><tab>*`) | B | `keymaps[]` + label |
| `gco`/`gcO`, `[b`/`]b`, `<leader>bo`, buffer-move | B | `keymaps[]` only (no new groups) |
| Snacks `<leader>u*` toggles | neither — Lua | `luaConfigRC` (Snacks toggle can't be declared in Nix); which-key rows still appear automatically because `:map()` sets descs |
| gitbrowse (`<leader>gy`) | extraPlugins | no module exists |

The Snacks case is the one exception to routes A/B, and worth understanding:
`Snacks.toggle.x():map("<leader>uX")` *is* a `vim.keymap.set` under the hood,
so it registers with which-key the same as anything else — escape-hatch Lua
bindings are menu-visible for free as long as they carry a desc.
