local M = {}
local api = require("nabu.api")
local chat = require("nabu.chat")

---@class UIState
---@field win number|nil Window handle
---@field prompt_buf number|nil Prompt buffer
---@field response_buf number|nil Response buffer
---@field prompt_win number|nil Prompt window
---@field response_win number|nil Response window
---@field is_open boolean Whether UI is open

M.state = {
  win = nil,
  prompt_buf = nil,
  response_buf = nil,
  prompt_win = nil,
  response_win = nil,
  is_open = false,
}

---Calculate window dimensions
---@param config NabuWindowConfig
---@return number, number, number, number
local function calculate_dimensions(config)
  local width = config.width
  local height = config.height
  
  -- Convert percentage strings to numbers
  if type(width) == "string" and width:match("%%$") then
    width = math.floor(vim.o.columns * tonumber(width:match("(%d+)%%")) / 100)
  end
  
  if type(height) == "string" and height:match("%%$") then
    height = math.floor(vim.o.lines * tonumber(height:match("(%d+)%%")) / 100)
  end
  
  local row = math.floor((vim.o.lines - height) / 2)
  local col = math.floor((vim.o.columns - width) / 2)
  
  return width, height, row, col
end

---Create prompt buffer
---@return number
local function create_prompt_buffer()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_option(buf, "buftype", "nofile")
  vim.api.nvim_buf_set_option(buf, "bufhidden", "wipe")
  vim.api.nvim_buf_set_option(buf, "filetype", "markdown")
  vim.api.nvim_buf_set_option(buf, "modifiable", true)
  
  -- Set initial prompt
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "# Ask Nabu", "", "" })
  
  return buf
end

---Create response buffer
---@return number
local function create_response_buffer()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_option(buf, "buftype", "nofile")
  vim.api.nvim_buf_set_option(buf, "bufhidden", "wipe")
  vim.api.nvim_buf_set_option(buf, "filetype", "markdown")
  vim.api.nvim_buf_set_option(buf, "modifiable", false)
  
  return buf
end

---Update response buffer with messages
local function update_response_buffer()
  local config = require("nabu").get_config()
  local state = chat.get_state()
  local buf = M.state.response_buf
  
  if not buf or not vim.api.nvim_buf_is_valid(buf) then
    return
  end
  
  vim.api.nvim_buf_set_option(buf, "modifiable", true)
  
  local lines = { "# Nabu Response", "" }
  
  -- Add model/agent info if configured
  if config.ui.show_model and config.model then
    table.insert(lines, "**Model:** " .. config.model)
  end
  
  if config.ui.show_agent and config.agent_id then
    table.insert(lines, "**Agent:** " .. config.agent_id)
  end
  
  if config.ui.show_model or config.ui.show_agent then
    table.insert(lines, "")
    table.insert(lines, "---")
    table.insert(lines, "")
  end
  
  -- Add messages
  for _, msg in ipairs(state.messages) do
    if msg.role == "user" then
      table.insert(lines, "## " .. config.ui.prompt_prefix .. msg.content)
    else
      table.insert(lines, "## " .. config.ui.response_prefix)
      table.insert(lines, "")
      -- Split response into lines
      for line in msg.content:gmatch("[^\r\n]+") do
        table.insert(lines, line)
      end
    end
    table.insert(lines, "")
    table.insert(lines, "---")
    table.insert(lines, "")
  end
  
  -- Show loading indicator
  if state.is_loading then
    table.insert(lines, "## " .. config.ui.response_prefix)
    table.insert(lines, "")
    table.insert(lines, "*Loading...*")
  end
  
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.api.nvim_buf_set_option(buf, "modifiable", false)
  
  -- Scroll to bottom
  if M.state.response_win and vim.api.nvim_win_is_valid(M.state.response_win) then
    vim.api.nvim_win_set_cursor(M.state.response_win, { #lines, 0 })
  end
end

---Setup keymaps for buffers
---@param prompt_buf number
---@param response_buf number
local function setup_keymaps(prompt_buf, response_buf)
  local config = require("nabu").get_config()
  
  -- Quit keymap for both buffers
  vim.keymap.set("n", config.keymaps.quit, function()
    M.close()
  end, { buffer = prompt_buf, desc = "Close Nabu" })
  
  vim.keymap.set("n", config.keymaps.quit, function()
    M.close()
  end, { buffer = response_buf, desc = "Close Nabu" })
  
  -- Send message keymap (in prompt buffer)
  vim.keymap.set("n", config.keymaps.send, function()
    M.send_current_message()
  end, { buffer = prompt_buf, desc = "Send message to Nabu" })
  
  -- New chat keymap
  vim.keymap.set("n", config.keymaps.new_chat, function()
    chat.new_chat()
    M.refresh()
  end, { buffer = prompt_buf, desc = "Start new chat" })
  
  vim.keymap.set("n", config.keymaps.new_chat, function()
    chat.new_chat()
    M.refresh()
  end, { buffer = response_buf, desc = "Start new chat" })
  
  -- History keymap
  vim.keymap.set("n", config.keymaps.history, function()
    M.show_history()
  end, { buffer = prompt_buf, desc = "Show chat history" })
  
  vim.keymap.set("n", config.keymaps.history, function()
    M.show_history()
  end, { buffer = response_buf, desc = "Show chat history" })
end

---Send current message from prompt buffer
function M.send_current_message()
  local buf = M.state.prompt_buf
  if not buf or not vim.api.nvim_buf_is_valid(buf) then
    return
  end
  
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  
  -- Skip header lines and empty lines
  local message_lines = {}
  local in_message = false
  
  for _, line in ipairs(lines) do
    if line:match("^#") then
      in_message = true
    elseif in_message and line ~= "" then
      table.insert(message_lines, line)
    end
  end
  
  local message = table.concat(message_lines, "\n"):gsub("^%s*(.-)%s*$", "%1")
  
  if message == "" then
    vim.notify("Nabu: Please enter a message", vim.log.levels.WARN)
    return
  end
  
  -- Send message
  chat.send_message(message, function(err, data)
    if not err then
      -- Clear prompt buffer
      vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "# Ask Nabu", "", "" })
      
      -- Update response buffer
      M.refresh()
    end
  end)
  
  -- Immediately update UI to show loading
  M.refresh()
end

---Refresh the UI
function M.refresh()
  update_response_buffer()
end

---Open the Nabu UI
function M.show()
  if M.state.is_open then
    return
  end
  
  local config = require("nabu").get_config()
  local width, height, row, col = calculate_dimensions(config.window)
  
  -- Create buffers
  M.state.prompt_buf = create_prompt_buffer()
  M.state.response_buf = create_response_buffer()
  
  -- Calculate split heights
  local prompt_height = config.window.prompt_height
  local response_height = height - prompt_height - 1 -- -1 for separator
  
  -- Create main window with response buffer
  M.state.response_win = vim.api.nvim_open_win(M.state.response_buf, true, {
    relative = "editor",
    width = width,
    height = response_height,
    row = row,
    col = col,
    style = "minimal",
    border = config.window.border,
    title = " Nabu - Response ",
    title_pos = "center",
  })
  
  -- Create prompt window below response window
  M.state.prompt_win = vim.api.nvim_open_win(M.state.prompt_buf, true, {
    relative = "editor",
    width = width,
    height = prompt_height,
    row = row + response_height + 1,
    col = col,
    style = "minimal",
    border = config.window.border,
    title = " Nabu - Prompt ",
    title_pos = "center",
  })
  
  -- Setup keymaps
  setup_keymaps(M.state.prompt_buf, M.state.response_buf)
  
  -- Update response buffer
  update_response_buffer()
  
  -- Focus prompt window
  vim.api.nvim_set_current_win(M.state.prompt_win)
  
  -- Move cursor to end of buffer
  local line_count = vim.api.nvim_buf_line_count(M.state.prompt_buf)
  vim.api.nvim_win_set_cursor(M.state.prompt_win, { line_count, 0 })
  
  M.state.is_open = true
  
  -- Setup autocommands for cleanup
  vim.api.nvim_create_autocmd({ "BufWipeout", "BufDelete" }, {
    buffer = M.state.prompt_buf,
    callback = function()
      M.close()
    end,
    once = true,
  })
end

---Close the Nabu UI
function M.close()
  if M.state.prompt_win and vim.api.nvim_win_is_valid(M.state.prompt_win) then
    vim.api.nvim_win_close(M.state.prompt_win, true)
  end
  
  if M.state.response_win and vim.api.nvim_win_is_valid(M.state.response_win) then
    vim.api.nvim_win_close(M.state.response_win, true)
  end
  
  M.state.prompt_win = nil
  M.state.response_win = nil
  M.state.prompt_buf = nil
  M.state.response_buf = nil
  M.state.is_open = false
end

---Toggle the Nabu UI
function M.toggle()
  if M.state.is_open then
    M.close()
  else
    M.show()
  end
end

---Check if UI is open
---@return boolean
function M.is_open()
  return M.state.is_open
end

---Show chat history selector
function M.show_history()
  local config = require("nabu").get_config()
  
  if not config.api_key or config.api_key == "" then
    vim.notify("Nabu: API key not set", vim.log.levels.ERROR)
    return
  end
  
  chat.load_chat(nil, function(err, data)
    if err then
      vim.notify("Nabu: Failed to load chat history - " .. err, vim.log.levels.ERROR)
      return
    end
    
    if not data or not data.chats or #data.chats == 0 then
      vim.notify("Nabu: No chat history found", vim.log.levels.INFO)
      return
    end
    
    -- Create selection list
    local items = {}
    for _, chat_item in ipairs(data.chats) do
      local title = chat_item.title or chat_item.chat_id or "Untitled"
      local date = chat_item.created_at or ""
      table.insert(items, {
        text = string.format("%s (%s)", title, date),
        chat_id = chat_item.chat_id,
      })
    end
    
    vim.ui.select(items, {
      prompt = "Select a chat:",
      format_item = function(item)
        return item.text
      end,
    }, function(choice)
      if choice then
        -- Load selected chat
        chat.load_chat(choice.chat_id, function(load_err, chat_data)
          if load_err then
            vim.notify("Nabu: Failed to load chat - " .. load_err, vim.log.levels.ERROR)
            return
          end
          
          -- Update chat state
          local state = chat.get_state()
          state.chat_id = choice.chat_id
          state.messages = chat_data.messages or {}
          
          -- Refresh UI
          if M.is_open() then
            M.refresh()
          else
            M.show()
          end
          
          vim.notify("Nabu: Chat loaded", vim.log.levels.INFO)
        end)
      end
    end)
  end)
end

---Show agent selector
function M.show_agent_selector()
  local config = require("nabu").get_config()
  
  if not config.api_key or config.api_key == "" then
    vim.notify("Nabu: API key not set", vim.log.levels.ERROR)
    return
  end
  
  api.get_agents(config.api_key, config.base_url, function(err, data)
    if err then
      vim.notify("Nabu: Failed to load agents - " .. err, vim.log.levels.ERROR)
      return
    end
    
    if not data or not data.agents or #data.agents == 0 then
      vim.notify("Nabu: No agents found", vim.log.levels.INFO)
      return
    end
    
    -- Add "None" option
    local items = { { text = "None (Default)", agent_id = nil } }
    
    for _, agent in ipairs(data.agents) do
      local name = agent.name or agent.agent_id or "Unnamed"
      local description = agent.description or ""
      table.insert(items, {
        text = string.format("%s - %s", name, description),
        agent_id = agent.agent_id,
      })
    end
    
    vim.ui.select(items, {
      prompt = "Select an agent:",
      format_item = function(item)
        return item.text
      end,
    }, function(choice)
      if choice then
        config.agent_id = choice.agent_id
        local msg = choice.agent_id and ("Agent set to: " .. choice.agent_id) or "Agent cleared"
        vim.notify("Nabu: " .. msg, vim.log.levels.INFO)
        
        if M.is_open() then
          M.refresh()
        end
      end
    end)
  end)
end

return M
