vim.pack.add({"https://github.com/folke/todo-comments.nvim"})

local ok, todo = pcall(require, "todo-comments")
if not ok then return end

todo.setup({
  keywords = {
    FIX  = { icon = " ", color = "error",   alt = { "FIXME", "BUG", "FIXIT" } },
    TODO = { icon = " ", color = "info" },
    HACK = { icon = " ", color = "warning" },
    WARN = { icon = " ", color = "warning", alt = { "WARNING" } },
    NOTE = { icon = " ", color = "hint",    alt = { "INFO" } },
    PERF = { icon = "󰅒 ", color = "default", alt = { "OPTIM", "PERFORMANCE" } },
  },
  highlight = {
    pattern = [[.*<(KEYWORDS)\s*:]],
  },
})

