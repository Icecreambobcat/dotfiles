local lsp = require "nvchad.configs.lspconfig"
local on_attach, on_init, capabilities = lsp.on_attach, lsp.on_init, lsp.capabilities
lsp.defaults()

-- LSP servers with default config
local servers = { "html", "cssls", "pyright", "clangd", "texlab", "bashls", "shuck", "markdown_oxide", "ts_ls", "postgres_lsp", "jsonls" }

-- Specific LSP configurations
-- Typescript (tsserver)
vim.lsp.config("ts_ls", {
  on_attach = on_attach,
  on_init = on_init,
  capabilities = capabilities,
})

-- bashls
vim.lsp.config("bashls", {
  on_attach = on_attach,
  on_init = on_init,
  capabilities = capabilities,
  filetypes = { "sh", "bash" },
})

vim.lsp.config("shuck", {
  on_attach = on_attach,
  on_init = on_init,
  capabilities = capabilities,
  filetypes = { "zsh" },
})

-- Markdown with additional capabilities
vim.lsp.config("markdown_oxide", {
  on_attach = on_attach,
  on_init = on_init,
  capabilities = vim.tbl_deep_extend("force", capabilities, {
    workspace = {
      didChangeWatchedFiles = {
        dynamicRegistration = true,
      },
    },
  }),
})

vim.lsp.enable(servers)
