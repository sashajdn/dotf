local M = {}

local cache_dir = vim.fn.stdpath("cache") .. "/ra-linked-projects"
local script_path = vim.fn.stdpath("config") .. "/scripts/ra_prune_workspace.py"
local linked_cache = {}
local pending_roots = {}

local function is_library(root)
  local cargo = vim.env.CARGO_HOME or vim.fn.expand("~/.cargo")
  local rustup = vim.env.RUSTUP_HOME or vim.fn.expand("~/.rustup")
  return vim.fs.relpath(cargo .. "/registry/src", root)
    or vim.fs.relpath(cargo .. "/git/checkouts", root)
    or vim.fs.relpath(rustup .. "/toolchains", root)
end

function M.root_dir(buf, on_dir)
  -- Enabling another server can replay FileType while Cargo is still running.
  pending_roots[buf] = nil
  local root = vim.fs.root(buf, { "Cargo.toml", "rust-project.json" })
  if not root then
    return on_dir(vim.fs.root(buf, ".git") or vim.uv.cwd())
  end

  -- A shared dependency buffer can outlive the workspace that opened it.
  if is_library(root) or vim.uv.fs_stat(root .. "/rust-project.json") then
    return on_dir(root)
  end
  if not vim.fs.root(vim.fs.dirname(root), "Cargo.toml") then
    return on_dir(root)
  end

  -- Neovim reuses clients by root. Let Cargo distinguish workspace members
  -- from excluded packages and independent projects in the same checkout.
  local file = vim.api.nvim_buf_get_name(buf)
  local cmd = { "cargo", "locate-project", "--workspace", "--message-format", "plain" }
  local function resolved(result)
    if pending_roots[buf] ~= resolved then
      return
    end
    pending_roots[buf] = nil
    if not vim.api.nvim_buf_is_loaded(buf) or vim.api.nvim_buf_get_name(buf) ~= file then
      return
    end
    if vim.bo[buf].filetype ~= "rust" or vim.bo[buf].buftype ~= "" then
      return
    end
    -- A retry that times out must not attach a second server at the member root.
    for _, client in ipairs(vim.lsp.get_clients({ name = "rust_analyzer", bufnr = buf, _uninitialized = true })) do
      if not client:is_stopped() and client.root_dir and vim.fs.relpath(client.root_dir, file) then
        return
      end
    end
    local manifest = result.code == 0 and result.signal == 0 and vim.trim(result.stdout or "") or ""
    on_dir(manifest ~= "" and vim.fs.dirname(manifest) or root)
  end
  pending_roots[buf] = resolved
  local opts = { cwd = root, text = true, timeout = 2000 }
  if not pcall(vim.system, cmd, opts, vim.schedule_wrap(resolved)) then
    resolved({})
  end
end

local function rustc_host()
  local output = vim.fn.systemlist({ "rustc", "-vV" })
  if vim.v.shell_error ~= 0 then
    return nil
  end
  for _, line in ipairs(output) do
    local host = line:match("^host:%s*(.+)$")
    if host then
      return vim.trim(host)
    end
  end
  return nil
end

local function find_manifest(root_dir)
  local matches = vim.fs.find({ "Cargo.toml" }, { path = root_dir, upward = true, limit = 1 })
  if #matches > 0 then
    return matches[1]
  end
  return nil
end

local function generate_linked_project(manifest_path)
  if vim.fn.filereadable(script_path) == 0 then
    vim.notify("rust-analyzer linked project script missing: " .. script_path, vim.log.levels.WARN)
    return nil
  end

  local cmd = { "python3", script_path, "--manifest-path", manifest_path, "--out-dir", cache_dir }
  local host_target = rustc_host()
  if host_target then
    table.insert(cmd, "--filter-platform")
    table.insert(cmd, host_target)
  end
  -- Include sysroot src so RA resolves std library types fast.
  -- table.insert(cmd, "--skip-sysroot-src")
  local output = vim.fn.system(cmd)
  if vim.v.shell_error ~= 0 then
    vim.notify("rust-analyzer linked project generation failed: " .. vim.trim(output), vim.log.levels.WARN)
    return nil
  end

  local linked = vim.trim(output)
  if linked == "" then
    return nil
  end
  return linked
end

function M.on_new_config(new_config, root_dir)
  local manifest_path = find_manifest(root_dir)
  if not manifest_path then
    return
  end

  local linked = linked_cache[manifest_path]
  if not linked then
    linked = generate_linked_project(manifest_path)
    if not linked then
      return
    end
    linked_cache[manifest_path] = linked
  end

  new_config.settings = new_config.settings or {}
  new_config.settings["rust-analyzer"] = new_config.settings["rust-analyzer"] or {}
  new_config.settings["rust-analyzer"].cargo = new_config.settings["rust-analyzer"].cargo or {}
  if new_config.settings["rust-analyzer"].cargo.target == nil then
    new_config.settings["rust-analyzer"].cargo.target = rustc_host()
  end
  new_config.settings["rust-analyzer"].linkedProjects = { linked }
end

return M
