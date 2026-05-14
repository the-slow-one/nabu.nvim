local M = {}
local curl = require("plenary.curl")

---@class NabuMessage
---@field role string "user" or "assistant"
---@field content string Message content

---@class NabuChatRequest
---@field message string User message
---@field chat_id string|nil Chat ID for continuing conversation
---@field model string|nil Model to use
---@field agents string[]|nil Agent IDs to use
---@field max_tokens number|nil Maximum tokens
---@field temperature number|nil Temperature
---@field rag_top_k number|nil RAG top K
---@field org_specific_search boolean|nil Org-specific search

---Get API headers
---@param api_key string
---@return table
local function get_headers(api_key)
  return {
    ["x-nabu-key"] = api_key,
    ["Content-Type"] = "application/json",
  }
end

---Create a new chat
---@param api_key string
---@param base_url string
---@param callback function
function M.create_chat(api_key, base_url, callback)
  curl.post(base_url .. "/create_chat", {
    headers = get_headers(api_key),
    callback = function(response)
      if response.status == 200 then
        local ok, data = pcall(vim.json.decode, response.body)
        if ok then
          callback(nil, data)
        else
          callback("Failed to parse response", nil)
        end
      else
        callback("HTTP " .. response.status .. ": " .. response.body, nil)
      end
    end,
  })
end

---Send a chat message
---@param api_key string
---@param base_url string
---@param request NabuChatRequest
---@param callback function
function M.send_message(api_key, base_url, request, callback)
  local body = {
    message = request.message,
  }
  
  if request.chat_id then
    body.chat_id = request.chat_id
  end
  
  if request.model then
    body.model = request.model
  end
  
  if request.agents and #request.agents > 0 then
    body.agents = request.agents
  end
  
  if request.max_tokens then
    body.max_tokens = request.max_tokens
  end
  
  if request.temperature then
    body.temperature = request.temperature
  end
  
  if request.rag_top_k then
    body.rag_top_k = request.rag_top_k
  end
  
  if request.org_specific_search ~= nil then
    body.org_specific_search = request.org_specific_search
  end
  
  curl.post(base_url .. "/nabu_chat_v1", {
    headers = get_headers(api_key),
    body = vim.json.encode(body),
    callback = function(response)
      if response.status == 200 then
        local ok, data = pcall(vim.json.decode, response.body)
        if ok then
          callback(nil, data)
        else
          callback("Failed to parse response", nil)
        end
      else
        callback("HTTP " .. response.status .. ": " .. response.body, nil)
      end
    end,
  })
end

---Get chat history
---@param api_key string
---@param base_url string
---@param chat_id string|nil
---@param callback function
function M.get_chats(api_key, base_url, chat_id, callback)
  local url = base_url .. "/get_chats"
  if chat_id then
    url = base_url .. "/get_chat?chat_id=" .. chat_id
  end
  
  curl.get(url, {
    headers = get_headers(api_key),
    callback = function(response)
      if response.status == 200 then
        local ok, data = pcall(vim.json.decode, response.body)
        if ok then
          callback(nil, data)
        else
          callback("Failed to parse response", nil)
        end
      else
        callback("HTTP " .. response.status .. ": " .. response.body, nil)
      end
    end,
  })
end

---Get available agents
---@param api_key string
---@param base_url string
---@param callback function
function M.get_agents(api_key, base_url, callback)
  curl.get(base_url .. "/get_agents", {
    headers = get_headers(api_key),
    callback = function(response)
      if response.status == 200 then
        local ok, data = pcall(vim.json.decode, response.body)
        if ok then
          callback(nil, data)
        else
          callback("Failed to parse response", nil)
        end
      else
        callback("HTTP " .. response.status .. ": " .. response.body, nil)
      end
    end,
  })
end

return M
