local M = {}
local api = require("nabu.api")

---@class ChatState
---@field chat_id string|nil Current chat ID
---@field messages NabuMessage[] Chat messages
---@field is_loading boolean Whether a request is in progress

M.state = {
  chat_id = nil,
  messages = {},
  is_loading = false,
}

---Start a new chat
function M.new_chat()
  local config = require("nabu").get_config()
  
  if not config.api_key or config.api_key == "" then
    vim.notify("Nabu: API key not set", vim.log.levels.ERROR)
    return
  end
  
  api.create_chat(config.api_key, config.base_url, function(err, data)
    if err then
      vim.notify("Nabu: Failed to create chat - " .. err, vim.log.levels.ERROR)
      return
    end
    
    M.state.chat_id = data.chat_id
    M.state.messages = {}
    vim.notify("Nabu: New chat created", vim.log.levels.INFO)
    
    -- Refresh UI if open
    local ui = require("nabu.ui")
    if ui.is_open() then
      ui.refresh()
    end
  end)
end

---Send a message
---@param message string
---@param callback function|nil
function M.send_message(message, callback)
  local config = require("nabu").get_config()
  
  if not config.api_key or config.api_key == "" then
    vim.notify("Nabu: API key not set", vim.log.levels.ERROR)
    return
  end
  
  if M.state.is_loading then
    vim.notify("Nabu: Please wait for the current request to complete", vim.log.levels.WARN)
    return
  end
  
  -- Add user message to state
  table.insert(M.state.messages, {
    role = "user",
    content = message,
  })
  
  M.state.is_loading = true
  
  local request = {
    message = message,
    chat_id = M.state.chat_id,
    model = config.model,
    agents = config.agent_id and { config.agent_id } or nil,
    max_tokens = config.chat.max_tokens,
    temperature = config.chat.temperature,
    rag_top_k = config.chat.rag_top_k,
    org_specific_search = config.chat.org_specific_search,
  }
  
  api.send_message(config.api_key, config.base_url, request, function(err, data)
    M.state.is_loading = false
    
    if err then
      vim.notify("Nabu: Failed to send message - " .. err, vim.log.levels.ERROR)
      if callback then
        callback(err, nil)
      end
      return
    end
    
    -- Update chat_id if this was the first message
    if data.chat_id then
      M.state.chat_id = data.chat_id
    end
    
    -- Add assistant response to state
    if data.response then
      table.insert(M.state.messages, {
        role = "assistant",
        content = data.response,
      })
    end
    
    if callback then
      callback(nil, data)
    end
  end)
end

---Get current chat state
---@return ChatState
function M.get_state()
  return M.state
end

---Load chat history
---@param chat_id string|nil
---@param callback function
function M.load_chat(chat_id, callback)
  local config = require("nabu").get_config()
  
  if not config.api_key or config.api_key == "" then
    vim.notify("Nabu: API key not set", vim.log.levels.ERROR)
    return
  end
  
  api.get_chats(config.api_key, config.base_url, chat_id, function(err, data)
    if err then
      vim.notify("Nabu: Failed to load chat - " .. err, vim.log.levels.ERROR)
      if callback then
        callback(err, nil)
      end
      return
    end
    
    if callback then
      callback(nil, data)
    end
  end)
end

return M
