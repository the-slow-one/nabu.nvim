# Nabu.nvim

A Neovim plugin for interacting with AMD's Nabu AI platform directly from your editor.

## Features

- 🚀 Chat with Nabu AI from within Neovim
- 💬 Two-pane interface: prompt and response
- 📜 Access chat history
- 🤖 Support for Nabu agents
- ⌨️ Intuitive keybindings
- 🎨 Markdown rendering for responses
- 🔄 Create new chats and continue existing ones

## Requirements

- Neovim 0.12+
- [plenary.nvim](https://github.com/nvim-lua/plenary.nvim)
- Nabu API key (get it from [Nabu UI](https://nabu.amd.com))

## Installation

### Using [lazy.nvim](https://github.com/folke/lazy.nvim)

```lua
{
  "your-username/nabu.nvim",
  dependencies = {
    "nvim-lua/plenary.nvim",
  },
  keys = {
    { "<leader>nu", "<cmd>NabuToggle<cr>", desc = "Toggle Nabu" },
  },
  opts = {
    api_key = vim.env.NABU_API_KEY, -- Or set directly
    -- Optional configuration
    window = {
      width = "80%",
      height = "80%",
      border = "rounded",
      prompt_height = 8,
    },
    keymaps = {
      toggle = "<leader>nu",
      quit = "q",
      new_chat = "<leader>nc",
      send = "<CR>",
      history = "<leader>nh",
    },
  },
}
