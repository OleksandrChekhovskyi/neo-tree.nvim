pcall(require, "luacov")

local u = require("tests.utils")
local verify = require("tests.utils.verify")

local many = {}
for i = 1, 60 do
  many[i] = { name = string.format("file%02d.txt", i), type = "file", id = "many" .. i }
end

describe("Command: a tree hidden in the current window", function()
  local test = u.fs.init_test({
    items = {
      { name = "many", type = "dir", items = many },
      {
        name = "other",
        type = "dir",
        id = "other",
        items = { { name = "inner.txt", type = "file", id = "inner" } },
      },
    },
  })

  test.setup()

  local fs_tree = test.fs_tree

  after_each(function()
    u.clear_environment()
  end)

  ---@param file string
  local reveal = function(file)
    require("neo-tree.command").execute({ position = "current", reveal_file = file })
  end

  it("is shown again as it was when revealing a file it contains", function()
    local winid = vim.api.nvim_get_current_win()
    local inner = fs_tree.lookup["inner"].abspath
    local file = fs_tree.lookup["many40"].abspath
    reveal(inner)
    verify.filesystem_tree_node_is(inner, winid)
    reveal(file)
    verify.filesystem_tree_node_is(file, winid)

    -- A view Neovim does not put back by itself when the buffer is shown again.
    local state = assert(verify.get_state("filesystem", winid))
    local root = state.path
    local view = { topline = vim.fn.line(".") - 1, lnum = vim.fn.line(".") }
    vim.fn.winrestview(view)

    require("neo-tree.sources.filesystem.commands").open(state)
    verify.buf_name_is(file)

    reveal(file)
    -- Until the scan draws again, the reused buffer shows its old lines, already in place.
    u.eq(state.bufnr, vim.api.nvim_get_current_buf())
    u.eq(view, { topline = vim.fn.line("w0"), lnum = vim.fn.line(".") })

    verify.filesystem_tree_node_is(file, winid)
    u.eq(view, { topline = vim.fn.line("w0"), lnum = vim.fn.line(".") })
    u.eq(root, state.path)
    assert.is_true(state.tree:get_node(fs_tree.lookup["other"].abspath):is_expanded())
  end)

  test.teardown()
end)
