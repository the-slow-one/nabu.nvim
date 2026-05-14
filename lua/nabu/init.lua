local M = {}

local config = require("nabu.config")
local ui = require("nabu.ui")
local chat = require("nabu.chat")

---@class NabuConfig
---@field api_key string|nil Nabu API key
---@field base_url string Base URL for Nabu API
---@field model string|nil Default model to use
---@field agent_id string|nil Default agent ID
---@field window NabuWindowConfig Window configuration
---@field keymaps NabuKeymaps Keymap configuration

---@class NabuWindowConfig
---@field width number|string Window width (number or percentage string like "80%")
---@field height number|string Window height
---@field border string Border style
---@field prompt_height number Height of prompt pane
---@field response_height number Height of response pane

---@class NabuKeymaps
---@field toggle string Keymap to toggle Nabu UI
---@field quit string Keymap to quit Nabu UI
---@field new_chat string Keymap to start new chat
---@field send string Keymap to send message
---@field history string Keymap to view chat history

M.config = config.defaults

---Setup Nabu plugin
---@param opts NabuConfig|nil
function M.setup(opts)
  M.config = vim.tbl_deep_extend("force", config.defaults, opts or {})
  
  -- Validate API key
  if not M.config.api_key or M.config.api_key == "" then
    vim.notify(
      "Nabu: API key not set. Please set it in your config or via :NabuSetApiKey",
      vim.log.levels.WARN
    )
  end
  
  -- Setup commands
  vim.api.nvim_create_user_command("NabuToggle", function()
    ui.toggle()
  end, { desc = "Toggle Nabu chat interface" })
  
  vim.api.nvim_create_user_command("NabuNewChat", function()
    chat.new_chat()
    ui.show()
  end, { desc = "Start a new Nabu chat" })
  
  vim.api.nvim_create_user_command("NabuHistory", function()
    ui.show_history()
  end, { desc = "Show Nabu chat history" })
  
  vim.api.nvim_create_user_command("NabuSetApiKey", function(cmd_opts)
    local key = cmd_opts.args
    if key and key ~= "" then
      M.config.api_key = key
      vim.notify("Nabu: API key updated", vim.log.levels.INFO)
    else
      vim.ui.input({ prompt = "Enter Nabu API Key: " }, function(input)
        if input then
          M.config.api_key = input
          vim.notify("Nabu: API key updated", vim.log.levels.INFO)
        end
      end)
    end
  end, { nargs = "?", desc = "Set Nabu API key" })
  
  vim.api.nvim_create_user_command("NabuSelectAgent", function()
    ui.show_agent_selector()
  end, { desc = "Select Nabu agent" })
end

---Get current configuration
---@return NabuConfig
function M.get_config()
  return M.config
end

return M
