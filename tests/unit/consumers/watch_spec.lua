local nio = require("nio")
local stub = require("luassert.stub")
local neotest = require("neotest")
local Watcher = require("neotest.consumers.watch.watcher")
local watch = require("neotest.consumers.watch")

describe("watch consumer", function()
  local original_run = neotest.run

  after_each(function()
    watch.stop()
    neotest.run = original_run
    nio.lsp.get_clients:revert()
    Watcher.watch:revert()
  end)

  nio.tests.it("keeps discovery working during and after a failed start", function()
    local client = { listeners = {} }
    watch(client)
    local tree = {
      data = function()
        return { id = "test", name = "test", path = "test.lua" }
      end,
      get_key = function()
        return true
      end,
    }
    neotest.run = {
      get_tree_from_args = function()
        return tree
      end,
    }
    local methods = {
      textDocument_definition = function()
        return true
      end,
    }
    stub(nio.lsp, "get_clients", { { supports_method = methods } })
    local ready = nio.control.future()
    stub(Watcher, "watch", function()
      ready.wait()
      error("failed to build dependencies")
    end)

    watch.watch()
    assert.is_true(watch.is_watching("test"))
    client.listeners.discover_positions("adapter", tree)
    local ok, err = pcall(ready.set)
    assert.is_false(ok)
    assert.matches("failed to build dependencies", err)
    assert.is_false(watch.is_watching("test"))
    client.listeners.discover_positions("adapter", tree)
  end)
end)
