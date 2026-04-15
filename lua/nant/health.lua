local M = {}

function M.check()
    -- neovim >= 0.12 is necessary for the vim.pack APIs
    if vim.fn.has("nvim-0.12") == 0 then
        vim.health.error("vim.pack API requires at least neovim 0.12")
    else
        vim.health.ok("neovim >= 0.12")
    end

    -- git is used for evaluating upstream changes
    if vim.fn.executable("git") then
        vim.health.ok("git is installed")
    else
        vim.health.error("Cannot find git.")
    end
end

return M
