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
    if not client then return end
    client.server_capabilities.semanticTokensProvider = nil

    vim.api.nvim_create_autocmd("CursorHold", {
      buffer = ev.buf,
      callback = function()
        vim.diagnostic.open_float(nil, { focus = false })
      end
    })
  end
})
