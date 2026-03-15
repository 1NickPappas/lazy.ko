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

describe("lockfile.read — extra", function() -- extra
    it("returns empty entries when file does not exist", function()
        local lock = lockfile.new("/tmp/lazyko-test-nonexistent-" .. os.time() .. ".json")
        lock.write = function() return true end
        local entries, err = lock:read()
        assert.same({}, entries)
        assert.is_nil(err)
    end)

    it("returns empty entries for an empty file", function()
        local path = "/tmp/lazyko-test-empty-" .. os.time() .. ".json"
        local f = io.open(path, "w")
        f:write("")
        f:close()
        local lock = lockfile.new(path)
        lock.write = function() return true end
        local entries, err = lock:read()
        assert.same({}, entries)
        assert.is_nil(err)
        os.remove(path)
    end)

    it("returns error for invalid JSON", function()
        local path = "/tmp/lazyko-test-badjson-" .. os.time() .. ".json"
        local f = io.open(path, "w")
        f:write("not valid json{{{")
        f:close()
        local lock = lockfile.new(path)
        lock.write = function() return true end
        local entries, err = lock:read()
        assert.is_nil(entries)
        assert.is_string(err)
        assert.match("Failed to parse lockfile", err)
        os.remove(path)
    end)
end)

describe("lockfile.add — extra", function() -- extra
    it("upserts: second add overwrites first", function()
        local lock = lockfile.new("/tmp/lazyko-test-upsert-" .. os.time() .. ".json")
        lock.write = function() return true end
        lock:add({ repo = "a/b", name = "b", sha = "first", ref = "main" })
        lock:add({ repo = "a/b", name = "b", sha = "second", ref = "dev" })
        local entry = lock:get("a/b")
        assert.equal("second", entry.sha)
        assert.equal("dev", entry.ref)
    end)

    it("stores entry with nil optional fields", function()
        local lock = lockfile.new("/tmp/lazyko-test-nil-" .. os.time() .. ".json")
        lock.write = function() return true end
        lock:add({ repo = "a/b", name = nil, sha = "abc", ref = nil })
        local entry = lock:get("a/b")
        assert.is_not_nil(entry)
        assert.equal("abc", entry.sha)
    end)
end)
