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
