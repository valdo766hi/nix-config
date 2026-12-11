-- Run with the configured Neovim and an isolated HOME/XDG environment.
local vim = assert(rawget(_G, "vim"), "Run this test inside configured Neovim")
local ok, err = xpcall(function()
  assert(vim.v.errmsg == "", vim.v.errmsg)
  assert(vim.g.nvf_format_save == false, "format-on-save must remain disabled")
  assert(vim.o.laststatus == 3 and vim.o.winborder == "rounded")
  assert(vim.fn.maparg(" ff", "n"):find("fff", 1, true), "FFF mapping was overridden")
  assert(vim.fn.maparg("<C-h>", "n") == "<C-W>h", "window navigation was overridden")
  for _, key in ipairs({
    " cf", " bb", " bd", " bp", " fm", " tt", " gg", " 1", "<S-h>", "<S-l>",
    " sw", " sr", " gv", " gh", " qs", " ql", " th", " td", " tl", " db", " dc", "]]", "[[", "]f", "[f",
  }) do
    assert(vim.fn.maparg(key, "n") ~= "", "missing mapping: " .. key)
  end

  assert(vim.fn.maparg("gr", "n") == "", "gr would delay Neovim's native gr* mappings")
  assert(vim.fn.maparg("grr", "n"):find("lsp_references", 1, true), "references mapping was overridden")
  assert(vim.fn.maparg("gcc", "n") ~= "", "native comment mappings are missing")
  assert(vim.fn.maparg("s", "n", false, true).desc == "Flash", "flash jump is missing")
  assert(vim.fn.maparg("<C-Space>", "x", false, true).desc == "Flash Treesitter", "flash treesitter is missing")
  assert(vim.fn.maparg("S", "x", false, true).mode == "x", "visual surround is missing")
  assert(vim.fn.maparg("S", "x", false, true).desc == nil, "flash replaced visual surround")
  for _, command in ipairs({ "DirenvExport", "GrugFar", "DiffviewOpen", "Persisted" }) do
    assert(vim.fn.exists(":" .. command) == 2, "missing command: " .. command)
  end
  assert(vim.o.statuscolumn:find("snacks", 1, true), "Snacks statuscolumn is not active")
  local toggle_lines = vim.fn.maparg(" tl", "n", false, true).callback
  toggle_lines()
  assert(vim.diagnostic.config().virtual_lines.current_line and not vim.diagnostic.config().virtual_text)
  toggle_lines()
  assert(not vim.diagnostic.config().virtual_lines and vim.diagnostic.config().virtual_text.spacing == 2)
  local long = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_set_current_buf(long)
  vim.api.nvim_buf_set_lines(long, 0, -1, false, { string.rep("x", 79) })
  require("lz.n").trigger_load("smartcolumn-nvim")
  vim.api.nvim_exec_autocmds("BufEnter", { group = "SmartColumn" })
  assert(vim.wo.colorcolumn == "", "line-length guide shown for a short file")
  vim.api.nvim_buf_set_lines(long, 0, -1, false, { string.rep("x", 81) })
  vim.api.nvim_exec_autocmds("BufEnter", { group = "SmartColumn" })
  assert(vim.wo.colorcolumn == "80", "line-length guide missing past 80 columns")
  local toggle_column = vim.fn.maparg(" tc", "n", false, true).callback
  toggle_column()
  assert(vim.wo.colorcolumn == "", "line-length guide did not turn off")
  toggle_column()
  assert(vim.wo.colorcolumn == "80", "line-length guide did not turn back on")

  local dap = require("dap")
  for _, ft in ipairs({ "rust", "go", "python" }) do
    assert(dap.configurations[ft], "missing debug configuration: " .. ft)
  end

  require("lz.n").trigger_load("blink-cmp")
  local blink_config = require("blink.cmp.config")
  local preselect = blink_config.completion.list.selection.preselect
  assert(preselect == false or (type(preselect) == "function" and preselect({}) == false), "completion must not preselect")
  assert(vim.deep_equal(blink_config.keymap["<CR>"], { "accept", "fallback" }))
  local completion_list = require("blink.cmp.completion.list")
  local original_visible, original_selected = require("blink.cmp").is_visible, completion_list.get_selected_item
  require("blink.cmp").is_visible = function() return true end
  completion_list.get_selected_item = function() return nil end
  local accepted = require("blink.cmp").accept()
  require("blink.cmp").is_visible, completion_list.get_selected_item = original_visible, original_selected
  assert(not accepted, "Enter must not accept an unselected completion")
  assert(require("blink.cmp.fuzzy.rust"), "blink.cmp Rust fuzzy matcher is missing")

  require("lz.n").trigger_load("nvim-web-devicons")
  assert(require("nvim-web-devicons").get_icon("init.lua", "lua"), "file icons are missing")
  for _, name in ipairs({ "mini.ai", "nvim-surround", "lazydev", "oil", "conform", "bufferline" }) do
    assert(type(require(name)) == "table", "plugin did not load: " .. name)
  end
  local gitsigns = require("gitsigns")
  for _, action in ipairs({ "stage_hunk", "reset_hunk", "undo_stage_hunk", "preview_hunk", "blame_line", "diffthis" }) do
    assert(type(gitsigns[action]) == "function", "missing Git action: " .. action)
  end
  assert(vim.fn.maparg("ys", "n") ~= "", "surround mappings did not load")
  assert(type(require("luasnip").expand_or_locally_jumpable) == "function")
  vim.cmd("UndotreeToggle")
  vim.cmd("UndotreeHide")

  local buf = vim.api.nvim_create_buf(true, false)
  vim.api.nvim_set_current_buf(buf)
  vim.api.nvim_buf_set_name(buf, vim.fn.tempname() .. ".lua")
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "local value = 1" })
  for _, language in ipairs({ "lua", "nix", "go", "json", "yaml", "typescript", "tsx", "fish", "markdown", "toml", "nu" }) do
    local parser = vim.treesitter.get_parser(buf, language)
    assert(parser:parse()[1], "parser did not load: " .. language)
    assert(vim.treesitter.query.get(language, "highlights"), "missing highlights: " .. language)
  end
  local harpoon = require("harpoon")
  harpoon:list():add()
  assert(harpoon:list():length() == 1, "Harpoon did not bookmark the file")

  local code = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_set_current_buf(code)
  vim.bo[code].filetype = "lua"
  vim.api.nvim_buf_set_lines(code, 0, -1, false, { "local x = 1", "local function a()", "  return 1", "end" })
  vim.treesitter.start(code, "lua")
  vim.api.nvim_win_set_cursor(0, { 1, 0 })
  vim.fn.maparg("]f", "n", false, true).callback()
  assert(vim.api.nvim_win_get_cursor(0)[1] == 2, "]f did not jump to the next function")
  local fn = require("mini.ai").find_textobject("a", "f")
  assert(fn and fn.from.line == 2 and fn.to.line == 4, "af did not find the function")

  local conform = require("conform")
  for _, formatter in ipairs({ "alejandra", "stylua", "prettier" }) do
    assert(conform.get_formatter_info(formatter).available, "missing formatter: " .. formatter)
  end
  for _, ft in ipairs({ "typescriptreact", "javascriptreact", "toml", "fish" }) do
    for _, formatter in ipairs(assert(conform.formatters_by_ft[ft], "no formatter for " .. ft)) do
      assert(conform.get_formatter_info(formatter).available, "missing formatter: " .. formatter)
    end
  end
  local linters = require("lint").linters_by_ft
  assert(vim.deep_equal(linters.markdown, { "rumdl" }), "Markdown must lint with Rumdl only")
  assert(vim.deep_equal(linters.typescriptreact, { "eslint_d" }), "TSX must lint like TypeScript")
  assert(not pcall(require, "trouble"), "Trouble should not be installed")
  assert(vim.lsp.config.nixd.settings.nixd.options.nixos, "nixd option completion is missing")
  assert(vim.lsp.config["rust-analyzer"].settings["rust-analyzer"].checkOnSave == false, "cargo check must not run on save")
  for _, server in ipairs({ "nixd", "gopls", "vscode-json-language-server", "taplo", "fish-lsp", "nushell", "typescript-go" }) do
    local cmd = assert(vim.lsp.config[server], "missing LSP configuration: " .. server).cmd
    assert(type(cmd) == "table" and vim.fn.executable(cmd[1]) == 1, "missing LSP: " .. server)
  end
  assert(vim.tbl_contains(vim.lsp.config["typescript-go"].filetypes, "typescriptreact"))
  for _, executable in ipairs({ "git", "rg", "fd", "chafa", "lazygit", "diff" }) do
    assert(vim.fn.executable(executable) == 1, "missing runtime tool: " .. executable)
  end

  local preview_buf = vim.api.nvim_create_buf(false, true)
  local preview_win = vim.api.nvim_open_win(preview_buf, false, {
    relative = "editor", row = 0, col = 0, width = 40, height = 8,
  })
  local text_file = vim.fn.tempname() .. ".txt"
  vim.fn.writefile({ "preview works" }, text_file)
  local previewer = require("telescope.config").values.buffer_previewer_maker
  previewer(text_file, preview_buf, { winid = preview_win })
  assert(vim.wait(3000, function()
    return vim.api.nvim_buf_get_lines(preview_buf, 0, 1, false)[1] == "preview works"
  end), "Telescope text preview failed")
  vim.api.nvim_win_close(preview_win, true)

  local image_file = vim.fn.tempname() .. ".PNG"
  local result = vim.system({ "magick", "-size", "2x2", "xc:red", image_file }):wait()
  assert(result.code == 0, result.stderr)
  local image_buf = vim.api.nvim_create_buf(false, true)
  local image_win = vim.api.nvim_open_win(image_buf, false, {
    relative = "editor", row = 0, col = 0, width = 40, height = 8,
  })
  previewer(image_file, image_buf, { winid = image_win })
  assert(vim.wait(3000, function()
    return table.concat(vim.api.nvim_buf_get_lines(image_buf, 0, -1, false)):match("%S") ~= nil
  end), "Telescope image preview failed")
  vim.api.nvim_win_close(image_win, true)

  require("lz.n").trigger_load("telescope")
  local buf_picker = require("telescope.config").pickers.buffers
  assert(buf_picker and buf_picker.sort_mru and buf_picker.sort_lastused, "Telescope buffers picker must sort by MRU")

  local snacks = require("snacks")
  local terminal = snacks.terminal(nil, { interactive = false })
  assert(vim.api.nvim_win_get_config(terminal.win).relative == "", "Fish terminal must remain a split")
  local terminal_buf = terminal.buf
  local shrink = assert(vim.fn.maparg("<leader>t-", "n", false, true).callback, "missing <leader>t- callback")
  local grow = assert(vim.fn.maparg("<leader>t+", "n", false, true).callback, "missing <leader>t+ callback")
  for _ = 1, 10 do
    shrink()
  end
  assert(vim.api.nvim_win_get_height(terminal.win) == 5, "terminal resize minimum failed")
  grow()
  assert(vim.api.nvim_win_get_height(terminal.win) == 10, "terminal resize grow failed")
  terminal:hide()
  assert(terminal:buf_valid(), "hiding a terminal killed its buffer")
  assert(snacks.terminal(nil, { interactive = false }).buf == terminal_buf, "terminal was not reused")
  terminal:close()
  assert(vim.wait(1000, function() return not vim.api.nvim_buf_is_valid(terminal_buf) end))

  -- Exercise LazyGit's window without opening a repository or writing its config.
  local lazygit = snacks.lazygit({ configure = false, interactive = false, args = { "--version" } })
  assert(vim.api.nvim_win_get_config(lazygit.win).relative == "editor", "LazyGit must open in a float")
  lazygit:close()

  vim.api.nvim_set_current_buf(buf)
  vim.bo[buf].modified = false
  local windows = #vim.api.nvim_tabpage_list_wins(0)
  snacks.bufdelete({ buf = buf })
  assert(#vim.api.nvim_tabpage_list_wins(0) == windows, "buffer deletion closed a split")
  assert(vim.v.errmsg == "", vim.v.errmsg)
  print("nvf smoke test passed")
end, debug.traceback)

if not ok then
  io.stderr:write(err .. "\n")
  vim.cmd("cquit 1")
else
  vim.cmd("qa!")
end
