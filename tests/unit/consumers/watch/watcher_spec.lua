local nio = require("nio")
local a = nio.tests
local config = require("neotest.config")
local subprocess = require("neotest.lib.subprocess")
local Watcher = require("neotest.consumers.watch.watcher")

describe("watcher", function()
  local dir = vim.fn.tempname()
  local file = dir .. "/main.c"
  local dep = dir .. "/helper.c"
  local dep_from_lsp = vim.uri_to_fname(vim.uri_from_fname(dep))
  local requested

  local lsp_client = {
    request = {
      textDocument_definition = function(params)
        requested[#requested + 1] = { params.position.line, params.position.character }
        return nil, { uri = vim.uri_from_fname(dep) }
      end,
    },
  }

  local function linked_files()
    return Watcher:new(lsp_client):_get_linked_files(file, dir, {
      filter_path = function()
        return true
      end,
    })
  end

  before_each(function()
    vim.fn.mkdir(dir, "p")
    vim.fn.writefile({ "int main(void) { return helper(); }" }, file)
    vim.fn.writefile({ "int helper(void) { return 0; }" }, dep)
    requested = {}
    if not subprocess.enabled() then
      subprocess.init()
    end
  end)

  after_each(function()
    config.setup({})
  end)

  a.it("parses with a string query from the user config in the subprocess", function()
    config.setup({ watch = { symbol_queries = { c = "(call_expression) @symbol" } } })
    assert.True(subprocess.enabled())

    assert.are.same({ file, dep_from_lsp }, linked_files())
    assert.are.same({ { 0, 24 } }, requested)
  end)

  a.it("parses with a function query from the user config", function()
    config.setup({
      watch = {
        symbol_queries = {
          c = function()
            return { { 0, 4, 0, 8 } }
          end,
        },
      },
    })

    assert.are.same({ file, dep_from_lsp }, linked_files())
    assert.are.same({ { 0, 4 } }, requested)
  end)
end)
