-- Dynamic LazyVim integration with `hyprtheme` (~/.local/state/hyprtheme/current/nvim-theme.lua).
-- Synchronizes colorschemes, Snacks Explorer (file tree), Floating window borders (single vs rounded),
-- OLED-safe dimmed static UI chrome (Explorer input box, title badge, SnacksIndentScope vertical line,
-- and Lualine corner badges), Treesitter, and Lazygit live reload.

local state_dir = vim.fn.expand("~/.local/state/hyprtheme/current")
local state_file = state_dir .. "/nvim-theme.lua"
local lazygit_file = state_dir .. "/lazygit.yml"

local function read_theme_spec()
  local ok, spec = pcall(dofile, state_file)
  if ok and type(spec) == "table" and type(spec.colorscheme) == "string" then
    return spec
  end
  return {
    id = "catppuccin-mocha",
    colorscheme = "catppuccin-mocha",
    background = "dark",
    transparent = false,
    bg_override = "",
    border_style = "rounded",
    border_mode = "color",
    oled_safe = false,
    monochrome = false,
  }
end

local function blend_hex(bg_hex, fg_hex, ratio)
  if type(bg_hex) ~= "string" or type(fg_hex) ~= "string" then
    return fg_hex or "#52525b"
  end
  local b = bg_hex:gsub("^#", "")
  local f = fg_hex:gsub("^#", "")
  if #b ~= 6 or #f ~= 6 then
    return fg_hex
  end
  local br, bg, bb = tonumber(b:sub(1, 2), 16), tonumber(b:sub(3, 4), 16), tonumber(b:sub(5, 6), 16)
  local fr, fg, fb = tonumber(f:sub(1, 2), 16), tonumber(f:sub(3, 4), 16), tonumber(f:sub(5, 6), 16)
  if not (br and bg and bb and fr and fg and fb) then
    return fg_hex
  end
  local r = math.floor(br * (1 - ratio) + fr * ratio + 0.5)
  local g = math.floor(bg * (1 - ratio) + fg * ratio + 0.5)
  local bl = math.floor(bb * (1 - ratio) + fb * ratio + 0.5)
  return string.format("#%02x%02x%02x", math.min(255, r), math.min(255, g), math.min(255, bl))
end

local function hex_lum(hex)
  if type(hex) ~= "string" then
    return 0.5
  end
  local h = hex:gsub("^#", "")
  if #h ~= 6 then
    return 0.5
  end
  local function lin(v)
    local s = (tonumber(v, 16) or 128) / 255
    return (s <= 0.04045) and (s / 12.92) or (((s + 0.055) / 1.055) ^ 2.4)
  end
  return 0.2126 * lin(h:sub(1, 2)) + 0.7152 * lin(h:sub(3, 4)) + 0.0722 * lin(h:sub(5, 6))
end

local function contrast_fg(bg_hex, dark_fg, light_fg)
  local lb = hex_lum(bg_hex)
  local ld = hex_lum(dark_fg or "#111113")
  local ll = hex_lum(light_fg or "#ffffff")
  local cd = (math.max(lb, ld) + 0.05) / (math.min(lb, ld) + 0.05)
  local cl = (math.max(lb, ll) + 0.05) / (math.min(lb, ll) + 0.05)
  return (cl >= cd) and (light_fg or "#ffffff") or (dark_fg or "#111113")
end

local function build_lualine_theme(spec)
  local c = spec.colors
  if not c then
    return "auto"
  end

  local acc_fg = c.accent_fg or c.accent1
  local on_acc = c.on_accent or contrast_fg(c.accent1, "#111113", "#ffffff")
  local is_light = spec.background == "light"
  local vis_accent = blend_hex(acc_fg, is_light and "#000000" or "#ffffff", 0.18)

  local is_oled_dark = (spec.oled_safe == true) and (spec.background ~= "light")
  if is_oled_dark then
    -- OLED-safe statusline: dark surface pill + colored bold text (eliminates bright static corner blocks)
    local main_bg = (spec.bg_override and spec.bg_override ~= "") and spec.bg_override or c.bg
    local pill_bg = c.surface
    local base_b = { fg = c.text, bg = blend_hex(main_bg, c.surface, 0.55) }
    local base_c = { fg = c.subtext, bg = main_bg }
    local ins_fg = spec.monochrome and c.accent2 or c.ok
    local vis_fg = spec.monochrome and vis_accent or c.accent2
    local cmd_fg = spec.monochrome and acc_fg or c.warn
    return {
      normal = { a = { fg = acc_fg, bg = pill_bg, gui = "bold" }, b = base_b, c = base_c },
      insert = { a = { fg = ins_fg, bg = pill_bg, gui = "bold" }, b = base_b, c = base_c },
      visual = { a = { fg = vis_fg, bg = pill_bg, gui = "bold" }, b = base_b, c = base_c },
      replace = { a = { fg = c.urgent, bg = pill_bg, gui = "bold" }, b = base_b, c = base_c },
      command = { a = { fg = cmd_fg, bg = pill_bg, gui = "bold" }, b = base_b, c = base_c },
      terminal = { a = { fg = acc_fg, bg = pill_bg, gui = "bold" }, b = base_b, c = base_c },
      inactive = {
        a = { fg = c.subtext, bg = main_bg },
        b = { fg = c.subtext, bg = main_bg },
        c = { fg = c.subtext, bg = main_bg },
      },
    }
  end

  if not spec.monochrome then
    return "auto"
  end

  local vis_bg = blend_hex(c.accent1, is_light and "#000000" or "#ffffff", 0.14)
  local base_b = { fg = c.text, bg = c.surface }
  local base_c = { fg = c.subtext, bg = c.bg }
  return {
    normal = { a = { fg = on_acc, bg = c.accent1, gui = "bold" }, b = base_b, c = base_c },
    insert = { a = { fg = contrast_fg(c.accent2, "#111113", "#ffffff"), bg = c.accent2, gui = "bold" }, b = base_b, c = base_c },
    visual = { a = { fg = contrast_fg(vis_bg, "#111113", "#ffffff"), bg = vis_bg, gui = "bold" }, b = base_b, c = base_c },
    replace = { a = { fg = contrast_fg(c.urgent, "#111113", "#ffffff"), bg = c.urgent, gui = "bold" }, b = base_b, c = base_c },
    command = { a = { fg = on_acc, bg = c.accent1, gui = "bold" }, b = base_b, c = base_c },
    terminal = { a = { fg = on_acc, bg = c.accent1, gui = "bold" }, b = base_b, c = base_c },
    inactive = {
      a = { fg = c.subtext, bg = c.bg },
      b = { fg = c.subtext, bg = c.bg },
      c = { fg = c.subtext, bg = c.bg },
    },
  }
end

local function set_hl_all(groups, val)
  for _, grp in ipairs(groups) do
    pcall(vim.api.nvim_set_hl, 0, grp, val)
  end
end

local function apply_hyprtheme_overrides(spec)
  local c = spec.colors
  local is_oled_dark = (spec.oled_safe == true) and (spec.background ~= "light")
  local acc_fg = c and (c.accent_fg or c.accent1) or nil
  local on_acc = c and (c.on_accent or contrast_fg(c.accent1, "#111113", "#ffffff")) or "#ffffff"

  if c then
    local cur_norm = vim.api.nvim_get_hl(0, { name = "Normal", link = false }) or {}
    local main_bg = (spec.bg_override and spec.bg_override ~= "") and spec.bg_override
      or (cur_norm.bg and string.format("#%06x", cur_norm.bg))
      or c.bg
    local float_bg = spec.transparent and "NONE" or ((c.mantle and c.mantle ~= "#000000") and c.mantle or main_bg)
    local eff_border = (spec.border_mode == "none") and c.border_inactive or (c.border_active or c.border_inactive)

    if spec.transparent then
      set_hl_all({
        "Normal",
        "NormalNC",
        "NormalFloat",
        "SignColumn",
        "FoldColumn",
        "SnacksNormal",
        "SnacksNormalNC",
        "SnacksPicker",
        "SnacksPickerList",
        "SnacksPickerPreview",
        "SnacksPickerInput",
        "SnacksPickerBox",
        "NeoTreeNormal",
        "NeoTreeNormalNC",
      }, { bg = "NONE" })
    else
      if spec.bg_override and spec.bg_override ~= "" then
        for _, grp in ipairs({ "Normal", "NormalNC", "SignColumn", "FoldColumn", "EndOfBuffer" }) do
          local cur = vim.api.nvim_get_hl(0, { name = grp, link = false }) or {}
          cur.bg = main_bg
          pcall(vim.api.nvim_set_hl, 0, grp, cur)
        end
      end

      -- Unified Explorer (Snacks.explorer / Neo-tree), Picker, Terminal & Floating window surfaces
      set_hl_all({
        "NormalFloat",
        "SnacksNormal",
        "SnacksNormalNC",
        "SnacksPicker",
        "SnacksPickerList",
        "SnacksPickerPreview",
        "SnacksPickerInput",
        "SnacksPickerBox",
        "NeoTreeNormal",
        "NeoTreeNormalNC",
      }, { fg = c.text, bg = float_bg })
    end

    set_hl_all({
      "FloatBorder",
      "SnacksPickerBorder",
      "SnacksPickerListBorder",
      "SnacksPickerPreviewBorder",
      "NeoTreeFloatBorder",
    }, { fg = c.border_inactive, bg = float_bg })

    -- Explorer search box & Picker outer box follow user's chosen accent/border color
    set_hl_all({
      "SnacksPickerInputBorder",
      "SnacksPickerBoxBorder",
    }, { fg = eff_border, bg = float_bg })

    -- Title badge ("Explorer", picker titles): dark surface + accent text in OLED-safe mode, solid pill otherwise
    local title_hl = is_oled_dark and { fg = acc_fg, bg = c.surface, bold = true }
      or { fg = on_acc, bg = c.accent1, bold = true }
    set_hl_all({
      "FloatTitle",
      "SnacksTitle",
      "SnacksPickerTitle",
      "SnacksPickerListTitle",
      "SnacksPickerInputTitle",
      "SnacksPickerPreviewTitle",
      "SnacksPickerBoxTitle",
    }, title_hl)

    local sep_col = is_oled_dark and blend_hex(main_bg, c.border_inactive, 0.65) or c.border_inactive
    set_hl_all({ "WinSeparator", "VertSplit", "NeoTreeWinSeparator" }, { fg = sep_col, bg = spec.transparent and "NONE" or main_bg })
    set_hl_all({ "SnacksPickerListCursorLine", "SnacksPickerPreviewCursorLine", "CursorLine" }, { bg = c.surface })
    pcall(vim.api.nvim_set_hl, 0, "Visual", { bg = c.surface })

    -- Indent guide lines & active vertical scope line (OLED-safe dimmed scope so static column doesn't burn in)
    local passive_indent = spec.monochrome
        and (spec.background == "light" and "#e4e4e7" or "#18181d")
      or blend_hex(main_bg, c.border_inactive, 0.55)
    set_hl_all({ "SnacksPickerTree", "SnacksIndent", "IblIndent" }, { fg = passive_indent })

    local scope_col
    if is_oled_dark then
      if spec.border_mode ~= "none" and c.border_active and c.border_active:lower() ~= c.accent1:lower() then
        scope_col = blend_hex(c.border_active, c.text, 0.16)
      else
        scope_col = blend_hex(main_bg, acc_fg, 0.42)
      end
    else
      scope_col = (spec.border_mode ~= "none" and acc_fg) or acc_fg
    end
    set_hl_all({
      "SnacksIndentScope",
      "SnacksIndentChunk",
      "IblScope",
      "MiniIndentscopeSymbol",
    }, { fg = scope_col })
    for i = 1, 8 do
      pcall(vim.api.nvim_set_hl, 0, "SnacksIndent" .. i, { fg = passive_indent })
    end

    set_hl_all({ "SnacksPickerMatch", "SnacksPickerPrompt", "SnacksPickerSelected" }, { fg = acc_fg, bold = true })
    pcall(vim.api.nvim_set_hl, 0, "MatchParen", { fg = acc_fg, bg = c.surface, bold = true })
  end

  -- Swiss Brutalist Monochrome (Nothing OS / Teenage Engineering): crisp zinc + accent code highlights
  if spec.monochrome and c then
    local is_light_mono = spec.background == "light"
    local ink_strong = is_light_mono and "#111113" or "#fafafa"
    local ink_main = is_light_mono and "#18181b" or "#e4e4e7"
    local ink_mid = is_light_mono and "#27272a" or "#d4d4d8"
    local ink_str = is_light_mono and "#52525b" or "#a1a1aa"
    local ink_muted = is_light_mono and "#71717a" or "#71717a"
    local ink_comment = is_light_mono and "#63636e" or "#71717a"
    local accent_const = blend_hex(acc_fg, is_light_mono and "#000000" or "#ffffff", 0.16)

    set_hl_all({ "Directory", "SnacksPickerDirectory" }, { fg = ink_main, bold = true })
    set_hl_all({ "SnacksPickerDir", "SnacksPickerPathHidden", "SnacksPickerTotals", "NonText" }, { fg = ink_muted })
    set_hl_all({ "SnacksPickerFile" }, { fg = ink_mid })
    set_hl_all({
      "SnacksDashboardHeader",
      "SnacksDashboardIcon",
      "SnacksDashboardKey",
      "SnacksDashboardSpecial",
      "Title",
      "CursorLineNr",
    }, { fg = acc_fg, bold = true })
    set_hl_all({ "SnacksDashboardDesc", "SnacksDashboardFooter" }, { fg = c.text })

    -- Treesitter & Vim syntax groups in Swiss Brutalist Monochrome + dynamic theme accent
    set_hl_all({
      "Keyword",
      "Conditional",
      "Repeat",
      "Statement",
      "Operator",
      "PreProc",
      "Special",
      "@keyword",
      "@keyword.function",
      "@keyword.return",
      "@keyword.operator",
      "@keyword.import",
      "@keyword.conditional",
      "@keyword.repeat",
      "@operator",
      "@punctuation.special",
    }, { fg = acc_fg, bold = true })

    set_hl_all({
      "Function",
      "@function",
      "@function.call",
      "@function.builtin",
      "@function.method",
      "@function.method.call",
      "@constructor",
    }, { fg = ink_strong, bold = true })

    set_hl_all({
      "Type",
      "StorageClass",
      "Structure",
      "@type",
      "@type.builtin",
      "@type.definition",
      "@module",
    }, { fg = ink_mid })

    set_hl_all({
      "Identifier",
      "@variable",
      "@variable.builtin",
      "@variable.parameter",
      "@variable.member",
      "@property",
    }, { fg = ink_main })

    set_hl_all({ "String", "Character", "@string" }, { fg = ink_str })
    set_hl_all({
      "Constant",
      "Number",
      "Boolean",
      "Float",
      "@constant",
      "@constant.builtin",
      "@number",
      "@boolean",
      "@string.escape",
    }, { fg = accent_const })

    set_hl_all({ "Comment", "@comment" }, { fg = ink_comment, italic = true })
    set_hl_all({ "LineNr" }, { fg = ink_comment })
    set_hl_all({ "Delimiter", "@punctuation.bracket", "@punctuation.delimiter" }, { fg = ink_muted })

    -- Re-assert OLED-safe scope line after Special is set to acc_fg (SnacksIndentScope links to Special by default)
    if is_oled_dark then
      local main_bg = (spec.bg_override and spec.bg_override ~= "") and spec.bg_override or c.bg
      local scope_col = (spec.border_mode ~= "none" and c.border_active and c.border_active:lower() ~= c.accent1:lower())
          and blend_hex(c.border_active, c.text, 0.16)
        or blend_hex(main_bg, acc_fg, 0.42)
      set_hl_all({ "SnacksIndentScope", "SnacksIndentChunk", "IblScope", "MiniIndentscopeSymbol" }, { fg = scope_col })
    end
  end
end

local function sync_open_float_borders(border_style)
  local target = (border_style == "single") and "single" or "rounded"
  pcall(function()
    vim.o.winborder = target
  end)
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    local ok, cfg = pcall(vim.api.nvim_win_get_config, win)
    if ok and cfg and cfg.relative and cfg.relative ~= "" and cfg.border then
      local is_full_box = false
      if cfg.border == "rounded" or cfg.border == "single" then
        is_full_box = true
      elseif type(cfg.border) == "table" and #cfg.border == 8 then
        local c1, c3, c5, c7 = cfg.border[1], cfg.border[3], cfg.border[5], cfg.border[7]
        local function tok(x)
          local s = type(x) == "table" and x[1] or x
          return type(s) == "string" and s ~= "" and s ~= " "
        end
        is_full_box = tok(c1) and tok(c3) and tok(c5) and tok(c7)
      end
      if is_full_box then
        pcall(vim.api.nvim_win_set_config, win, { border = target })
      end
    end
  end
end

local function refresh_live_ui(spec)
  sync_open_float_borders(spec.border_style)

  -- 1) Refresh Lualine theme dynamically
  if package.loaded["lualine"] then
    pcall(function()
      local ll = require("lualine")
      local cfg = ll.get_config()
      cfg.options = cfg.options or {}
      cfg.options.theme = build_lualine_theme(spec)
      ll.setup(cfg)
    end)
  end

  -- 2) Refresh Snacks.lazygit terminals (respawn in-place if visible, or drop hidden stale instance)
  if package.loaded["snacks"] then
    pcall(function()
      local Snacks = require("snacks")
      if Snacks.terminal and Snacks.terminal.list then
        for _, term in ipairs(Snacks.terminal.list()) do
          local bname = (term.buf and vim.api.nvim_buf_is_valid(term.buf)) and vim.api.nvim_buf_get_name(term.buf) or ""
          local is_lg = bname:find("lazygit", 1, true) ~= nil
            or (type(term.cmd) == "table" and term.cmd[1] == "lazygit")
            or (type(term.cmd) == "string" and term.cmd:find("lazygit", 1, true) ~= nil)
          if is_lg then
            local was_visible = term.win and vim.api.nvim_win_is_valid(term.win)
            local cwd = term.opts and term.opts.cwd or nil
            pcall(vim.api.nvim_buf_delete, term.buf, { force = true })
            if was_visible and Snacks.lazygit and Snacks.lazygit.open then
              vim.schedule(function()
                pcall(Snacks.lazygit.open, { cwd = cwd })
              end)
            end
          end
        end
      end
    end)
  end

  pcall(vim.cmd, "redraw!")
end

local watcher_started = false
local last_sig = ""
local apply_hyprtheme

local function get_state_sig(spec)
  local uv = vim.uv or vim.loop
  local st = uv and uv.fs_stat and uv.fs_stat(state_file)
  local mtime = st and st.mtime and (tostring(st.mtime.sec) .. ":" .. tostring(st.mtime.nsec)) or ""
  return table.concat({
    tostring(spec.id),
    tostring(spec.colorscheme),
    tostring(spec.background),
    tostring(spec.oled_safe),
    tostring(spec.border_mode),
    tostring(spec.colors and spec.colors.accent1),
    tostring(spec.colors and spec.colors.border_active),
    mtime,
  }, "|")
end

local function start_theme_watcher()
  if watcher_started then
    return
  end
  watcher_started = true
  vim.fn.mkdir(state_dir, "p")
  local uv = vim.uv or vim.loop
  if not uv or not uv.new_fs_event then
    return
  end
  local handle = uv.new_fs_event()
  if not handle then
    return
  end
  local timer = uv.new_timer and uv.new_timer() or nil
  handle:start(state_dir, {}, function(err, filename)
    if err then
      return
    end
    if not filename or filename == "nvim-theme.lua" then
      if timer then
        timer:stop()
        timer:start(45, 0, function()
          vim.schedule(function()
            apply_hyprtheme(true)
          end)
        end)
      else
        vim.schedule(function()
          apply_hyprtheme(true)
        end)
      end
    end
  end)
end

apply_hyprtheme = function(is_live)
  local spec = read_theme_spec()
  local sig = get_state_sig(spec)
  if is_live and sig ~= "" and sig == last_sig then
    return
  end
  last_sig = sig

  vim.env.LG_CONFIG_FILE = lazygit_file
  pcall(function()
    vim.o.winborder = (spec.border_style == "single") and "single" or "rounded"
  end)

  local grp = vim.api.nvim_create_augroup("hyprtheme_colorscheme_sync", { clear = true })
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = grp,
    callback = function()
      apply_hyprtheme_overrides(read_theme_spec())
    end,
  })

  vim.o.background = (spec.background == "light") and "light" or "dark"
  local ok = pcall(vim.cmd.colorscheme, spec.colorscheme)
  if not ok then
    if not pcall(vim.cmd.colorscheme, "catppuccin-mocha") then
      pcall(vim.cmd.colorscheme, "tokyonight")
    end
  end
  apply_hyprtheme_overrides(spec)

  if is_live then
    refresh_live_ui(spec)
  end
  start_theme_watcher()
end

_G.HyprthemeApply = apply_hyprtheme

return {
  { "AlexvZyl/nordic.nvim", lazy = true },
  { "rose-pine/neovim", name = "rose-pine", lazy = true },
  { "rebelot/kanagawa.nvim", lazy = true },
  {
    "neanias/everforest-nvim",
    lazy = true,
    config = function()
      require("everforest").setup({ background = "hard", italics = true })
    end,
  },
  { "datsfilipe/vesper.nvim", lazy = true },
  { "nyoom-engineering/oxocarbon.nvim", lazy = true, build = false },
  { "scottmckendry/cyberdream.nvim", lazy = true, opts = { variant = "auto" } },
  {
    "nvim-lualine/lualine.nvim",
    optional = true,
    opts = function(_, opts)
      opts.options = opts.options or {}
      opts.options.theme = build_lualine_theme(read_theme_spec())
    end,
  },
  {
    "folke/snacks.nvim",
    optional = true,
    opts = {
      lazygit = {
        configure = false,
      },
    },
  },
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = function()
        apply_hyprtheme(false)
      end,
    },
  },
}
