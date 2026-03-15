local spec = require("spec")

describe("spec.normalize", function()
    it("converts a string shortcut to a full entry", function()
        local entry, err = spec.normalize("owner/repo")
        assert.is_nil(err)
        assert.equal("owner/repo", entry.repo)
        assert.is_false(entry.pin)
        assert.is_true(entry.enabled)
        assert.equal(50, entry.priority)
        assert.is_false(entry.lazy)
        assert.is_nil(entry.branch)
        assert.is_nil(entry.tag)
        assert.is_nil(entry.commit)
    end)

    it("extracts repo from positional [1] with extra fields", function()
        local entry, err = spec.normalize({ "owner/repo", tag = "v1.0" })
        assert.is_nil(err)
        assert.equal("owner/repo", entry.repo)
        assert.equal("v1.0", entry.tag)
    end)

    it("accepts explicit repo key", function()
        local entry, err = spec.normalize({ repo = "owner/repo" })
        assert.is_nil(err)
        assert.equal("owner/repo", entry.repo)
    end)

    it("returns error for non-string, non-table input", function()
        local entry, err = spec.normalize(42)
        assert.is_nil(entry)
        assert.is_string(err)
    end)

    it("returns error when repo is missing", function()
        local entry, err = spec.normalize({ pin = true })
        assert.is_nil(entry)
        assert.is_string(err)
    end)
end)

describe("spec.validate", function()
    local function make(overrides)
        local entry = {
            repo = "owner/repo",
            pin = false,
            lazy = false,
            enabled = true,
            priority = 50,
            dependencies = {},
        }
        if overrides then
            for k, v in pairs(overrides) do entry[k] = v end
        end
        return entry
    end

    it("accepts a valid normalized entry", function()
        local ok, errs = spec.validate(make())
        assert.is_true(ok)
        assert.is_nil(errs)
    end)

    it("rejects a bad repo pattern", function()
        local ok, errs = spec.validate(make({ repo = "noslash" }))
        assert.is_false(ok)
        assert.truthy(#errs > 0)
    end)

    it("rejects multiple refs", function()
        local ok, errs = spec.validate(make({ branch = "main", tag = "v1" }))
        assert.is_false(ok)
        assert.truthy(#errs > 0)
    end)

    it("rejects wrong type for pin", function()
        local ok, errs = spec.validate(make({ pin = "yes" }))
        assert.is_false(ok)
        assert.truthy(#errs > 0)
    end)

    it("rejects wrong type for priority", function()
        local ok, errs = spec.validate(make({ priority = "high" }))
        assert.is_false(ok)
        assert.truthy(#errs > 0)
    end)

    it("rejects wrong type for dependencies", function()
        local ok, errs = spec.validate(make({ dependencies = "foo" }))
        assert.is_false(ok)
        assert.truthy(#errs > 0)
    end)
end)

describe("spec.normalize — extra", function() -- extra
    it("returns error for nil input", function()
        local entry, err = spec.normalize(nil)
        assert.is_nil(entry)
        assert.is_string(err)
    end)

    it("returns error when positional [1] is non-string", function()
        local entry, err = spec.normalize({ 123 })
        assert.is_nil(entry)
        assert.is_string(err)
    end)
end)

describe("spec.validate — extra", function() -- extra
    local function make(overrides)
        local entry = {
            repo = "owner/repo",
            pin = false,
            lazy = false,
            enabled = true,
            priority = 50,
            dependencies = {},
        }
        if overrides then
            for k, v in pairs(overrides) do entry[k] = v end
        end
        return entry
    end

    it("rejects empty string repo", function()
        local ok, errs = spec.validate(make({ repo = "" }))
        assert.is_false(ok)
        assert.truthy(#errs > 0)
    end)

    it("rejects nil repo", function()
        local ok, errs = spec.validate({ pin = false, lazy = false, enabled = true, priority = 50, dependencies = {} })
        assert.is_false(ok)
        assert.truthy(#errs > 0)
    end)

    it("rejects three refs set simultaneously", function()
        local ok, errs = spec.validate(make({ branch = "main", tag = "v1", commit = "abc" }))
        assert.is_false(ok)
        local found = false
        for _, e in ipairs(errs) do
            if e:match("only one of") then found = true end
        end
        assert.is_true(found)
    end)

    it("rejects string lazy", function()
        local ok, errs = spec.validate(make({ lazy = "true" }))
        assert.is_false(ok)
        assert.truthy(#errs > 0)
    end)

    it("rejects number enabled", function()
        local ok, errs = spec.validate(make({ enabled = 1 }))
        assert.is_false(ok)
        assert.truthy(#errs > 0)
    end)

    it("rejects table init", function()
        local ok, errs = spec.validate(make({ init = {} }))
        assert.is_false(ok)
        assert.truthy(#errs > 0)
    end)
end)

describe("spec.parse — extra", function() -- extra
    it("returns empty specs and errors for empty config", function()
        -- Stub spec.load to return an empty table
        local original_load = spec.load
        spec.load = function() return {}, nil end
        local specs, errors = spec.parse("dummy")
        spec.load = original_load
        assert.same({}, specs)
        assert.same({}, errors)
    end)

    it("collects valid entries and errors from mixed input", function()
        local original_load = spec.load
        spec.load = function()
            return {
                "owner/good",
                42,                -- invalid: not string or table
                "also/valid",
            }, nil
        end
        local specs, errors = spec.parse("dummy")
        spec.load = original_load
        assert.equal(2, #specs)
        assert.equal("owner/good", specs[1].repo)
        assert.equal("also/valid", specs[2].repo)
        assert.equal(1, #errors)
    end)
end)
