local scanner = require("scanner")

describe("scanner._guess_repo", function()
    -- _guess_repo is called on a scanner instance but only uses its args
    local s

    before_each(function()
        -- Minimal scanner with empty lockfile/specs
        local mock_lock = { all = function() return {} end }
        s = scanner.new(mock_lock, {}, {})
    end)

    it("extracts repo from a GitHub homepage URL", function()
        local meta = { homepage = "https://github.com/foo/bar" }
        local guess = s:_guess_repo("bar", meta)
        assert.equal("foo/bar", guess.repo)
        assert.equal("high", guess.confidence)
    end)

    it("falls back to koreader/<name> when meta is nil", function()
        local guess = s:_guess_repo("myplugin", nil)
        assert.equal("koreader/myplugin", guess.repo)
        assert.equal("low", guess.confidence)
    end)

    it("falls back to koreader/<name> for non-GitHub homepage", function()
        local meta = { homepage = "https://gitlab.com/foo/bar" }
        local guess = s:_guess_repo("bar", meta)
        assert.equal("koreader/bar", guess.repo)
        assert.equal("low", guess.confidence)
    end)
end)
