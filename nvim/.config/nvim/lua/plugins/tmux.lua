local in_rex = vim.env.REX_BLOCK ~= nil and vim.env.TMUX == nil

local function rex_navigate(window_direction, rex_direction)
  return function()
    local window = vim.api.nvim_get_current_win()
    vim.cmd.wincmd(window_direction)
    if vim.api.nvim_get_current_win() == window then
      vim.system({ "rex", "do", "focus_pane", "direction=" .. rex_direction })
    end
  end
end

local tmux_keys = {
  { "<c-h>", "<cmd><C-U>TmuxNavigateLeft<cr>" },
  { "<c-j>", "<cmd><C-U>TmuxNavigateDown<cr>" },
  { "<c-k>", "<cmd><C-U>TmuxNavigateUp<cr>" },
  { "<c-l>", "<cmd><C-U>TmuxNavigateRight<cr>" },
  { "<c-\\>", "<cmd><C-U>TmuxNavigatePrevious<cr>" },
}

local rex_keys = {
  { "<c-h>", rex_navigate("h", "left") },
  { "<c-j>", rex_navigate("j", "down") },
  { "<c-k>", rex_navigate("k", "up") },
  { "<c-l>", rex_navigate("l", "right") },
}

return {
  "christoomey/vim-tmux-navigator",
  init = function()
    if in_rex then
      vim.g.tmux_navigator_no_mappings = 1
    end
  end,
  cmd = {
    "TmuxNavigateLeft",
    "TmuxNavigateDown",
    "TmuxNavigateUp",
    "TmuxNavigateRight",
    "TmuxNavigatePrevious",
  },
  keys = in_rex and rex_keys or tmux_keys,
}
