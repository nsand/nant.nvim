local M = {}

local _name = "nant.nvim"
local _cache = {}
local _isResolving = false

local default_interval = 3600
local config = {
    schedule = {
        enabled = true, -- If false, just checks at startup
        --- Scheduled interval between upstream checks
        interval = default_interval
    },
    status = {
        icon = ""
    }
}

--- For all plugins managed by vim.pack, checks if there are upstream changes. This
--- is an asynchronous call that completes once all git operations complete.
local function check()
    local plugins = vim.pack.get()
    local processed = 0
    local pending = {}
    _isResolving = true
    for _, plugin in ipairs(plugins) do
        local comp = "HEAD"
        if plugin.spec.version ~= nil then
            comp = "refs/heads/" .. plugin.spec.version
        end
        vim.system({ "git", "-C", plugin.path, "ls-remote", "origin", comp }, { text = true }, function(result)
            processed = processed + 1
            if result.code == 0 then
                local ref = vim.split(vim.trim(result.stdout), "%s+")
                if type(ref) == "table" and #ref > 0 and ref[1] ~= plugin.rev then
                    table.insert(pending, { name = plugin.spec.name, src = plugin.spec.src, ref = { current = plugin.rev, upstream = ref[1] } })
                end
            end
            if processed == #plugins then
                _cache = pending
                _isResolving = false
            end
        end)
    end
end

--- Converts interval in seconds to interval in milliseconds. If it's not a number, falls back
--- to 3600 seconds.
--- @param interval number the number of seconds
--- @return number
local function resolve_interval(interval)
    if type(interval) ~= "number" then
        if interval ~= nil then
            vim.notify(_name .. " has a non-number (" .. interval .. ") interval, falling back to the default", vim.log.levels.WARN, { title = _name })
        end
        interval = default_interval
    end
    return interval * 1000
end

function M.setup(opts)
    if vim.fn.has("nvim-0.12") == 0 then
        vim.notify(_name .. " requires at least neovim 0.12", vim.log.levels.ERROR, { title = _name })
        return
    end

    config = vim.tbl_deep_extend("force", config, opts or {})

    if config.schedule.enabled then
        local pack_timer = vim.uv.new_timer()
        if pack_timer ~= nil then
            local interval = resolve_interval(config.schedule.interval)
            pack_timer:start(interval, interval, vim.schedule_wrap(function()
                -- Check status and update the cache
                check()
            end))
        end
    end

    -- Check immediately
    check()

    -- When plugins change, the cache of upstream updates may need refreshed
    local debounce
    local hook = function(evt)
        local kind = evt.data.kind
        if kind == "update" or kind == "delete" then
            -- Check on delete as well, since it may have contributed to the displayed update count
            if debounce ~= nil then
                debounce:stop()
            end
            debounce = vim.defer_fn(function()
                -- Currently getting on event per plugin, don't flood the checking
                debounce = nil
                check()
            end, 1000)
        end
    end
    vim.api.nvim_create_autocmd('PackChanged', { callback = hook })
end

--- Statusline function that returns whether there are pending upstream plugin changes.
---
---@return boolean # Are there any plugins with upstream changes
function M.has_upates()
    return #_cache > 0
end

--- Statusline function that returns the number of pending upstream plugin changes.
--- By default, it is prefixed with an icon.
---
---@return string # How many plugins have upstream changes
function M.status()
    local result = ""
    if #_cache > 0 then
        local prefix = ""
        if config.status.icon ~= nil then
            prefix = config.status.icon .. " "
        end
        result = prefix .. #_cache
    end
    return result
end

function M.upstream_changes()
    return _cache
end

--- Returns whether the plugin is actively resolving upstream plugin changes
---
---@return boolean # Are upstream plugin changes being evaluated
function M.is_resolving()
    return _isResolving
end

return M
