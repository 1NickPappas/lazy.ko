local sync = require("sync")

describe("sync.compute_status", function()
    it("classifies specs as installed, pinned, missing, or orphaned", function()
        local specs = {
            { repo = "a/b" },
            { repo = "c/d", pin = true },
            { repo = "e/f" },
        }

        -- Mock lockfile with entries for a/b, c/d, and an orphan
        local lock_entries = {
            ["a/b"] = { name = "b", repo = "a/b", sha = "aaa", ref = "main" },
            ["c/d"] = { name = "d", repo = "c/d", sha = "bbb", ref = "main" },
            ["orphan/z"] = { name = "z", repo = "orphan/z", sha = "zzz", ref = "main" },
        }
        local mock_lock = {
            all = function() return lock_entries end,
        }

        local s = sync.new(specs, mock_lock, nil, nil)

        -- Set up lfs.attributes so dirs exist for a/b and c/d but not e/f
        local plugins_dir = "/tmp/test-plugins"
        _G._mock_lfs_attributes[plugins_dir .. "/b.koplugin"] = { mode = "directory" }
        _G._mock_lfs_attributes[plugins_dir .. "/d.koplugin"] = { mode = "directory" }

        local statuses = s:compute_status(plugins_dir)

        assert.equal("installed", statuses["a/b"].status)
        assert.equal("pinned", statuses["c/d"].status)
        assert.equal("missing", statuses["e/f"].status)
        assert.equal("orphaned", statuses["orphan/z"].status)
    end)
end)
