local cmp = require("lualine.component"):extend()
local nant = require("nant")

local default_options = {
    icon = "",
    always_show = false,
    interval = 3600 -- Can set to 0 to prevent scheduled checks
}

function cmp:init(options)
    cmp.super.init(self, options)
    self.options = vim.tbl_deep_extend("keep", self.options or {}, default_options)
    nant.schedule(self.options.interval)
end

function cmp:update_status()
    local changes = nant.upstream_changes() or {}
    local status = ""

    if #changes > 0 or self.options.always_show then
        status = "" .. #changes
    end

    return status
end

return cmp
