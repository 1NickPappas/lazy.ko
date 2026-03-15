--[[--
Plugin spec parser — loads, normalizes, and validates user plugin declarations.

@module koplugin.spec
--]]--

local spec = {}

local REPO_PATTERN = "^[%w%.%-_]+/[%w%.%-_]+$"

local DEFAULTS = {
    branch = nil,
    tag = nil,
    commit = nil,
    pin = false,
    lazy = false,
    enabled = true,
    priority = 50,
    event = nil,
    cond = nil,
    init = nil,
    config = nil,
    dependencies = {},
}

function spec.load(config_path)
    local ok, result = pcall(dofile, config_path)
    if not ok then
        return nil, "Failed to load config: " .. tostring(result)
    end
    if type(result) ~= "table" then
        return nil, "Config must return a table"
    end
    return result, nil
end

function spec.normalize(raw)
    if type(raw) == "string" then
        raw = { repo = raw }
    end
    if type(raw) ~= "table" then
        return nil, "Spec entry must be a string or table"
    end

    local entry = {}
    -- "owner/repo" as first positional element
    if raw[1] and not raw.repo then
        entry.repo = raw[1]
    else
        entry.repo = raw.repo
    end

    if type(entry.repo) ~= "string" then
        return nil, "Spec entry missing repo field"
    end

    -- Copy known fields, apply defaults
    for key, default in pairs(DEFAULTS) do
        if raw[key] ~= nil then
            entry[key] = raw[key]
        else
            entry[key] = default
        end
    end

    return entry, nil
end

function spec.validate(entry)
    local errors = {}

    if not entry.repo or not entry.repo:match(REPO_PATTERN) then
        errors[#errors + 1] = "repo must match 'owner/repo' pattern, got: " .. tostring(entry.repo)
    end

    -- At most one version pin
    local ref_count = 0
    if entry.branch then ref_count = ref_count + 1 end
    if entry.tag then ref_count = ref_count + 1 end
    if entry.commit then ref_count = ref_count + 1 end
    if ref_count > 1 then
        errors[#errors + 1] = entry.repo .. ": only one of branch/tag/commit may be set"
    end

    -- Type checks
    if entry.pin ~= nil and type(entry.pin) ~= "boolean" then
        errors[#errors + 1] = entry.repo .. ": pin must be boolean"
    end
    if entry.lazy ~= nil and type(entry.lazy) ~= "boolean" then
        errors[#errors + 1] = entry.repo .. ": lazy must be boolean"
    end
    if entry.enabled ~= nil and type(entry.enabled) ~= "boolean" then
        errors[#errors + 1] = entry.repo .. ": enabled must be boolean"
    end
    if entry.priority ~= nil and type(entry.priority) ~= "number" then
        errors[#errors + 1] = entry.repo .. ": priority must be a number"
    end
    if entry.dependencies ~= nil and type(entry.dependencies) ~= "table" then
        errors[#errors + 1] = entry.repo .. ": dependencies must be a table"
    end
    if entry.init ~= nil and type(entry.init) ~= "function" then
        errors[#errors + 1] = entry.repo .. ": init must be a function"
    end
    if entry.config ~= nil and type(entry.config) ~= "function" then
        errors[#errors + 1] = entry.repo .. ": config must be a function"
    end

    if #errors > 0 then
        return false, errors
    end
    return true, nil
end

function spec.parse(config_path)
    local raw, err = spec.load(config_path)
    if not raw then
        return {}, { err }
    end

    local specs = {}
    local errors = {}

    for i, raw_entry in ipairs(raw) do
        local entry, norm_err = spec.normalize(raw_entry)
        if not entry then
            errors[#errors + 1] = "Entry " .. i .. ": " .. norm_err
        else
            local ok, val_errs = spec.validate(entry)
            if not ok then
                for _, e in ipairs(val_errs) do
                    errors[#errors + 1] = e
                end
            else
                specs[#specs + 1] = entry
            end
        end
    end

    return specs, errors
end

return spec
