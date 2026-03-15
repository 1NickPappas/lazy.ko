local lockfile = require("lockfile")

describe("lockfile", function()
    local lock

    before_each(function()
        -- Create lockfile with a path that won't exist, so it starts empty
        lock = lockfile.new("/tmp/lazyko-test-nonexistent-lock.json")
        -- Stub write to avoid filesystem side effects
        lock.write = function(self) return true, nil end
    end)

    it("returns nil for unknown repo", function()
        assert.is_nil(lock:get("a/b"))
    end)

    it("stores and retrieves an entry", function()
        lock:add({ repo = "a/b", name = "b", sha = "abc", ref = "main" })
        local entry = lock:get("a/b")
        assert.is_not_nil(entry)
        assert.equal("a/b", entry.repo)
        assert.equal("b", entry.name)
        assert.equal("abc", entry.sha)
        assert.equal("main", entry.ref)
    end)

    it("returns all entries", function()
        lock:add({ repo = "a/b", name = "b", sha = "abc", ref = "main" })
        lock:add({ repo = "c/d", name = "d", sha = "def", ref = "dev" })
        local all = lock:all()
        assert.is_not_nil(all["a/b"])
        assert.is_not_nil(all["c/d"])
    end)

    it("removes an entry", function()
        lock:add({ repo = "a/b", name = "b", sha = "abc", ref = "main" })
        lock:remove("a/b")
        assert.is_nil(lock:get("a/b"))
    end)
end)
