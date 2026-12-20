vim.lsp.enable({
  "lua_ls",
  "pyright",
  "ruff",
  "gopls",
  "bashls",
  "yamlls",
  "dockerls",
})

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(ev)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if client then client.server_capabilities.semanticTokensProvider = nil end
  end,
})

-- Show the error when the cursor rests on it
vim.api.nvim_create_autocmd("CursorHold", {
  callback = function() vim.diagnostic.open_float(nil, { focus = false }) end,
})
