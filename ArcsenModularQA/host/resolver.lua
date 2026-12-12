-- Bundling glue. The module state and import order remain lazy and cached,
-- with each source function isolated in its original lexical scope.
local loaded, loading = {}, {}
local function resolve(key)
    if loaded[key] ~= nil then return loaded[key] end
    if loading[key] then error("QA_DEPENDENCY_CYCLE:" .. key, 0) end
    local factory = factories[key]
    if not factory then error("QA_DEPENDENCY_MISSING", 0) end
    loading[key] = true
    local namespace = key:match("^([^:]+):")
    local ok, value = pcall(factory, function(path)
        local name = type(path) == "string" and path:match("^%./([%w_]+)$")
        if not name then error("QA_DEPENDENCY_PATH_REJECTED", 0) end
        return resolve(namespace .. ":" .. name)
    end, nil)
    loading[key] = nil
    if not ok then error("QA_MODULE_INITIALIZATION_FAILED:" .. key, 0) end
    if type(value) ~= "table" and type(value) ~= "function" then
        error("QA_MODULE_RETURN_INVALID:" .. key, 0)
    end
    loaded[key] = value
    return value
end

