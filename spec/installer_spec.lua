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
