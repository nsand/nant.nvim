local cmp = require("lualine.component"):extend()
local nant = require("nant")

-- Options
-- interval
local default_options = {
    icon = "",
    always_show = false
}

function cmp:init(options)
    cmp.super.init(self, options)
    self.options = vim.tbl_deep_extend("keep", self.options or {}, default_options)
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
