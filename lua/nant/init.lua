local M = {}

local _name = "nant.nvim"
local _cache = {}
local _state = {
    _isResolving = false,
    _hasNotified = false
}

--- For all plugins managed by vim.pack, checks if there are upstream changes. This
--- is an asynchronous call that completes once all git operations complete.
local function check()
    if vim.fn.has("nvim-0.12") == 0 then
        if not _state.hasNotified then
            vim.notify(_name .. " requires at least neovim 0.12", vim.log.levels.ERROR, { title = _name })
            _state.hasNotified = true
        end
        return
    end

    local plugins = vim.pack.get()
    local processed = 0
    local pending = {}
    _state.isResolving = true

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
                _state.isResolving = false
            end
        end)
    end
end

--- Schedules checking for upstream changes to installed plugins. If provided an `interval`, this will periodically check for changes
--- after the initial check.
---
---@param interval number seconds between checking for upstream changes. If `0` or `nil` are provided, there is no periodic checking.
function M.schedule(interval)
    if type(interval) == "number" and interval > 0 then
        local pack_timer = vim.uv.new_timer()
        if pack_timer ~= nil then
            local as_millis = interval * 1000
            pack_timer:start(as_millis, as_millis, vim.schedule_wrap(function()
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

function M.upstream_changes()
    return _cache
end

--- Returns whether the plugin is actively resolving upstream plugin changes
---
---@return boolean # Are upstream plugin changes being evaluated
function M.is_resolving()
    return _state.isResolving
end

--- Sets up `nant` with provided config. Largely here for compatibility.
function M.setup()
end

return M
