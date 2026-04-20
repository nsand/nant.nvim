local cmp = require("lualine.component"):extend()
local nant = require("nant")

local default_options = {
    icon = ""
}

function cmp:init(options)
    cmp.super.init(self, options)
    self.options = vim.tbl_deep_extend("keep", self.options or {}, default_options)
end

function cmp:update_status()
    -- Return whatever the cache says it is
    local changes = nant.upstream_changes() or {}
    return "" .. #changes
end

return cmp
