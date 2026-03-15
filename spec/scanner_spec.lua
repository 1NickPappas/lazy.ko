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

describe("scanner._guess_repo — extra", function() -- extra
    local s

    before_each(function()
        local mock_lock = { all = function() return {} end }
        s = scanner.new(mock_lock, {}, {})
    end)

    it("still extracts repo from URL with trailing slash", function()
        local meta = { homepage = "https://github.com/foo/bar/" }
        local guess = s:_guess_repo("bar", meta)
        -- Pattern captures "foo/bar" before the trailing slash
        assert.equal("foo/bar", guess.repo)
        assert.equal("high", guess.confidence)
    end)

    it("extracts repo from URL with .git suffix", function()
        local meta = { homepage = "https://github.com/foo/bar.git" }
        local guess = s:_guess_repo("bar", meta)
        -- "bar.git" matches [%w%.%-_]+ since dots are allowed
        assert.equal("foo/bar.git", guess.repo)
        assert.equal("high", guess.confidence)
    end)

    it("extracts first two path segments from URL with subpath", function()
        local meta = { homepage = "https://github.com/foo/bar/tree/main" }
        local guess = s:_guess_repo("bar", meta)
        -- Pattern captures the first two path segments
        assert.equal("foo/bar", guess.repo)
        assert.equal("high", guess.confidence)
    end)
end)

describe("scanner.scan — extra", function() -- extra
    local s

    before_each(function()
        local mock_lock = { all = function() return {} end }
        s = scanner.new(mock_lock, {}, {})
    end)

    it("skips lazyko.koplugin itself", function()
        _G._mock_lfs_dir["/plugins"] = { "lazyko.koplugin", "other.koplugin" }
        local discovered = s:scan("/plugins")
        assert.equal(1, #discovered)
        assert.equal("other", discovered[1].name)
    end)

    it("skips managed and ignored plugins", function()
        local lock_entries = {
            ["owner/managed"] = { name = "managed", repo = "owner/managed", sha = "aaa", ref = "main" },
        }
        local mock_lock = { all = function() return lock_entries end }
        s = scanner.new(mock_lock, {}, { "ignored" })

        _G._mock_lfs_dir["/plugins"] = { "managed.koplugin", "ignored.koplugin", "new.koplugin" }
        local discovered = s:scan("/plugins")
        assert.equal(1, #discovered)
        assert.equal("new", discovered[1].name)
    end)
end)
