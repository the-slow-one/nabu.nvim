local M = {}

M.defaults = {
  api_key = vim.env.NABU_API_KEY or "",
  base_url = "https://mcp-platform.amd.com/mcp/nabu",
  model = nil, -- Use Nabu's default
  agent_id = nil, -- No agent by default
  
  window = {
    width = "80%",
    height = "80%",
    border = "rounded",
    prompt_height = 8,
    response_height = nil, -- Auto-calculated
  },
  
  keymaps = {
    toggle = "<leader>nu",
    quit = "q",
    new_chat = "<leader>nc",
    send = "<CR>",
    history = "<leader>nh",
  },
  
  -- Chat options
  chat = {
    max_tokens = nil,
    temperature = nil,
    rag_top_k = nil,
    org_specific_search = false,
  },
  
  -- UI options
  ui = {
    show_model = true,
    show_agent = true,
    prompt_prefix = "You: ",
    response_prefix = "Nabu: ",
    loading_spinner = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" },
  },
}

return M
