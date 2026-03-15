local version = require("version")

describe("version", function()
    it("has a semver string", function()
        assert.is_string(version.string)
        assert.truthy(version.string:match("^%d+%.%d+%.%d+$"))
    end)

    it("has a non-empty name", function()
        assert.is_string(version.name)
        assert.truthy(#version.name > 0)
    end)
end)
