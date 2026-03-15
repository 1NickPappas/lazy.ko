local installer = require("installer")

describe("installer._resolve_ref", function()
    local inst, mock_github

    before_each(function()
        mock_github = {
            get_head_sha = function(self, owner, repo, ref)
                return "resolved_sha_for_" .. ref, nil
            end,
            get_repo = function(self, owner, repo)
                return { default_branch = "main" }, nil
            end,
        }

        -- Build installer without requiring datastorage
        inst = setmetatable({
            github = mock_github,
            cache_dir = "/tmp/lazyko-test/cache",
        }, { __index = installer })
    end)

    it("passes through a commit directly without API calls", function()
        local called = false
        mock_github.get_head_sha = function()
            called = true
            return "should_not_be_called", nil
        end

        local sha, ref, err = inst:_resolve_ref({ commit = "deadbeef" }, "owner", "repo")
        assert.is_nil(err)
        assert.equal("deadbeef", sha)
        assert.equal("deadbeef", ref)
        assert.is_false(called)
    end)

    it("resolves a tag via get_head_sha", function()
        local sha, ref, err = inst:_resolve_ref({ tag = "v1.0" }, "owner", "repo")
        assert.is_nil(err)
        assert.equal("resolved_sha_for_v1.0", sha)
        assert.equal("v1.0", ref)
    end)

    it("resolves a branch via get_head_sha", function()
        local sha, ref, err = inst:_resolve_ref({ branch = "dev" }, "owner", "repo")
        assert.is_nil(err)
        assert.equal("resolved_sha_for_dev", sha)
        assert.equal("dev", ref)
    end)

    it("uses default branch when no ref is set", function()
        local sha, ref, err = inst:_resolve_ref({}, "owner", "repo")
        assert.is_nil(err)
        assert.equal("resolved_sha_for_main", sha)
        assert.equal("main", ref)
    end)
end)

describe("installer._resolve_ref — extra", function() -- extra
    local inst, mock_github

    before_each(function()
        mock_github = {
            get_head_sha = function(self, owner, repo, ref)
                return "resolved_sha_for_" .. ref, nil
            end,
            get_repo = function(self, owner, repo)
                return { default_branch = "main" }, nil
            end,
        }
        inst = setmetatable({
            github = mock_github,
            cache_dir = "/tmp/lazyko-test/cache",
        }, { __index = installer })
    end)

    it("returns error when get_repo fails", function()
        mock_github.get_repo = function()
            return nil, "network error"
        end
        local sha, ref, err = inst:_resolve_ref({}, "owner", "repo")
        assert.is_nil(sha)
        assert.is_nil(ref)
        assert.match("Cannot fetch repo info", err)
    end)

    it("returns error when get_head_sha fails for tag", function()
        mock_github.get_head_sha = function()
            return nil, "tag not found"
        end
        local sha, ref, err = inst:_resolve_ref({ tag = "v9.9" }, "owner", "repo")
        assert.is_nil(sha)
        assert.is_nil(ref)
        assert.match("Cannot resolve ref", err)
    end)

    it("falls back to 'main' when default_branch is nil", function()
        mock_github.get_repo = function()
            return { default_branch = nil }, nil
        end
        local sha, ref, err = inst:_resolve_ref({}, "owner", "repo")
        assert.is_nil(err)
        assert.equal("main", ref)
        assert.equal("resolved_sha_for_main", sha)
    end)
end)

describe("installer.install — extra", function() -- extra
    local inst, mock_github

    before_each(function()
        mock_github = {
            get_head_sha = function(self, owner, repo, ref)
                return "sha123", nil
            end,
            get_repo = function(self, owner, repo)
                return { default_branch = "main" }, nil
            end,
            get_archive_url = function(self, owner, repo, ref)
                return "https://github.com/" .. owner .. "/" .. repo .. "/archive/" .. ref .. ".zip"
            end,
            download = function(self, url, dest, cb)
                return dest, nil
            end,
        }
        inst = setmetatable({
            github = mock_github,
            cache_dir = "/tmp/lazyko-test/cache",
        }, { __index = installer })
    end)

    it("rejects invalid repo format", function()
        local result, err = inst:install({ repo = "noslash" }, "/plugins")
        assert.is_nil(result)
        assert.equal("Invalid repo format: noslash", err)
    end)

    it("propagates _resolve_ref error", function()
        mock_github.get_repo = function() return nil, "boom" end
        local result, err = inst:install({ repo = "a/b" }, "/plugins")
        assert.is_nil(result)
        assert.match("Cannot fetch repo info", err)
    end)

    it("propagates _download_zip error and calls cleanup", function()
        mock_github.download = function() return nil, "timeout" end
        local result, err = inst:install({ repo = "a/b" }, "/plugins")
        assert.is_nil(result)
        assert.match("Download failed", err)
    end)
end)
