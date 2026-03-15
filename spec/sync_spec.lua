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

describe("sync.compute_status — extra", function() -- extra
    it("classifies pinned spec as missing when directory absent", function()
        local specs = { { repo = "a/b", pin = true } }
        local lock_entries = {
            ["a/b"] = { name = "b", repo = "a/b", sha = "aaa", ref = "main" },
        }
        local mock_lock = { all = function() return lock_entries end }
        local s = sync.new(specs, mock_lock, nil, nil)

        -- No directory set in _mock_lfs_attributes → dir_exists = false
        local statuses = s:compute_status("/tmp/test-plugins")
        assert.equal("missing", statuses["a/b"].status)
    end)

    it("classifies as missing when lock entry name is nil", function()
        local specs = { { repo = "a/b" } }
        local lock_entries = {
            ["a/b"] = { name = nil, repo = "a/b", sha = "aaa", ref = "main" },
        }
        local mock_lock = { all = function() return lock_entries end }
        local s = sync.new(specs, mock_lock, nil, nil)

        local statuses = s:compute_status("/tmp/test-plugins")
        assert.equal("missing", statuses["a/b"].status)
    end)

    it("returns empty statuses for empty specs and lockfile", function()
        local mock_lock = { all = function() return {} end }
        local s = sync.new({}, mock_lock, nil, nil)
        local statuses = s:compute_status("/tmp/test-plugins")
        assert.same({}, statuses)
    end)
end)

describe("sync.check_updates — extra", function() -- extra
    it("keeps installed status when remote SHA matches", function()
        local specs = { { repo = "a/b" } }
        local lock_entries = {
            ["a/b"] = { name = "b", repo = "a/b", sha = "same_sha", ref = "main" },
        }
        local mock_lock = { all = function() return lock_entries end }
        local mock_gh = {
            get_head_sha = function(self, owner, name, ref)
                return "same_sha", nil
            end,
        }
        local s = sync.new(specs, mock_lock, nil, mock_gh)

        local plugins_dir = "/tmp/test-plugins"
        _G._mock_lfs_attributes[plugins_dir .. "/b.koplugin"] = { mode = "directory" }
        local statuses = s:compute_status(plugins_dir)
        local count = s:check_updates(statuses)

        assert.equal(0, count)
        assert.equal("installed", statuses["a/b"].status)
    end)

    it("marks update_available when remote SHA differs", function()
        local specs = { { repo = "a/b" } }
        local lock_entries = {
            ["a/b"] = { name = "b", repo = "a/b", sha = "old_sha", ref = "main" },
        }
        local mock_lock = { all = function() return lock_entries end }
        local mock_gh = {
            get_head_sha = function(self, owner, name, ref)
                return "new_sha", nil
            end,
        }
        local s = sync.new(specs, mock_lock, nil, mock_gh)

        local plugins_dir = "/tmp/test-plugins"
        _G._mock_lfs_attributes[plugins_dir .. "/b.koplugin"] = { mode = "directory" }
        local statuses = s:compute_status(plugins_dir)
        local count = s:check_updates(statuses)

        assert.equal(1, count)
        assert.equal("update_available", statuses["a/b"].status)
        assert.equal("new_sha", statuses["a/b"].remote_sha)
    end)
end)
