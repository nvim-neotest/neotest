local nio = require("nio")
local a = nio.tests
local sp = require("neotest.lib.subprocess")

describe("", function()
  if not sp.enabled() then
    sp.init()
  end

  a.it("is enabled", function()
    assert(sp.enabled())
  end)
  a.it("returns from function", function()
    local result = sp.call("function(msg) return msg .. ' world' end", { "hello" })
    assert.are.same("hello world", result)
  end)
  a.it("child is_child == true", function()
    local result = sp.call("require('neotest.lib.subprocess').is_child")
    assert.True(result)
  end)
  a.it("can load plenary in subprocess when available in parent", function()
    assert.True(pcall(require, "plenary.path"))

    local result = sp.call([[function()
    return pcall(require, "plenary.path")
  end]])
    assert.True(result)
  end)
  a.it("parent is_child == false", function()
    local result = sp.is_child()
    assert.False(result)
  end)
  a.it("can parse lua in subprocess", function()
    local result = sp.call([[function()
    local parser = vim.treesitter.get_string_parser("local x = 1", "lua")
    return parser:parse() ~= nil
  end]])
    assert.True(result)
  end)
  a.it("resolves parent-registered language aliases in subprocess", function()
    local ts = require("neotest.lib.treesitter")
    vim.filetype.add({ extension = { neotest_aliased_lua = "neotest_aliased_lua" } })
    vim.treesitter.language.register("lua", "neotest_aliased_lua")

    local tmp = vim.fn.tempname() .. ".neotest_aliased_lua"
    vim.fn.writefile({ "local function test_aliased() end" }, tmp)

    local opts = {}
    local ok, tree = pcall(
      ts.parse_positions,
      tmp,
      "(function_declaration name: (identifier) @test.name) @test.definition",
      opts
    )
    vim.fn.delete(tmp)

    assert.is_true(ok, tostring(tree))
    assert.is_nil(opts.lang)
    assert.are.same("test_aliased", tree:children()[1]:data().name)
  end)
end)
