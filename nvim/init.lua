vim.g.base46_cache = vim.fn.stdpath "data" .. "/base46/"
vim.g.mapleader = " "

-- bootstrap lazy and all plugins
local lazypath = vim.fn.stdpath "data" .. "/lazy/lazy.nvim"

if not vim.uv.fs_stat(lazypath) then
  local repo = "https://github.com/folke/lazy.nvim.git"
  vim.fn.system { "git", "clone", "--filter=blob:none", repo, "--branch=stable", lazypath }
end

vim.opt.rtp:prepend(lazypath)

local lazy_config = require "configs.lazy"

-- load plugins
require("lazy").setup({
  {
    "NvChad/NvChad",
    lazy = false,
    branch = "v2.5",
    import = "nvchad.plugins",
  },

  { import = "plugins" },
}, lazy_config)

-- load theme
dofile(vim.g.base46_cache .. "defaults")
dofile(vim.g.base46_cache .. "statusline")

require "options"
require "nvchad.autocmds"

vim.schedule(function()
  require "mappings"
end)

local root_names = { ".git", "Makefile", "ROOTFILE.ROOTFILE" }

vim.api.nvim_create_autocmd("BufEnter", {
  group = vim.api.nvim_create_augroup("MyAutoRoot", { clear = true }),
  callback = function(args)
    if vim.bo[args.buf].buftype ~= "" or vim.api.nvim_buf_get_name(args.buf) == "" then
      return
    end

    -- Equal priority: the nearest marker wins.
    local root = vim.fs.root(args.buf, { root_names }) or vim.env.HOME
    if root ~= vim.fn.getcwd() then
      vim.fn.chdir(root)
    end
  end,
})

local concealed = { tex = true, plaintex = true, latex = true, markdown = true }
vim.api.nvim_create_autocmd({ "BufWinEnter", "FileType" }, {
  group = vim.api.nvim_create_augroup("FileConceal", { clear = true }),
  callback = function(args)
    if args.buf == vim.api.nvim_get_current_buf() then
      vim.wo.conceallevel = concealed[vim.bo[args.buf].filetype] and 2 or 0
    end
  end,
})


local highlight_group = vim.api.nvim_create_augroup("YankHighlight", { clear = true })
vim.api.nvim_create_autocmd("TextYankPost", {
  callback = function()
    vim.hl.hl_op()
  end,
  group = highlight_group,
  pattern = "*",
})

local highlight = {
  "RainbowRed",
  -- "RainbowOrange",
  "RainbowYellow",
  "RainbowGreen",
  -- "RainbowCyan",
  "RainbowBlue",
  "RainbowViolet",
}

local CurrentScope = {
  "CurrentScope",
}

local hooks = require "ibl.hooks"
-- create the highlight groups in the highlight setup hook, so they are reset
-- every time the colorscheme changes
hooks.register(hooks.type.HIGHLIGHT_SETUP, function()
  vim.api.nvim_set_hl(0, "RainbowRed", { fg = "#E06C75" })
  vim.api.nvim_set_hl(0, "RainbowOrange", { fg = "#D19A66" })
  vim.api.nvim_set_hl(0, "RainbowYellow", { fg = "#E5C07B" })
  vim.api.nvim_set_hl(0, "RainbowGreen", { fg = "#98C379" })
  vim.api.nvim_set_hl(0, "RainbowCyan", { fg = "#56B6C2" })
  vim.api.nvim_set_hl(0, "RainbowBlue", { fg = "#61AFEF" })
  vim.api.nvim_set_hl(0, "RainbowViolet", { fg = "#C678DD" })
  vim.api.nvim_set_hl(0, "CurrentScope", { fg = "#FFFFFF" })
end)

require("ibl").setup { indent = { highlight = highlight }, scope = { highlight = CurrentScope } }

local latex_ts_disabled = vim.api.nvim_create_augroup("LatexTSDisabled", { clear = true })

-- Disable Tree-sitter in LaTeX buffers
vim.api.nvim_create_autocmd("FileType", {
  group = latex_ts_disabled,
  pattern = { "tex", "plaintex", "latex" },
  callback = function(args)
    vim.treesitter.stop(args.buf)
  end,
})
