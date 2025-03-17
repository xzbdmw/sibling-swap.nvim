local u = require('sibling-swap.utils')
local settings = require('sibling-swap.settings').settings
local ts_ok, ts_utils = pcall(require, 'nvim-treesitter.ts_utils')

if not ts_ok then
  return
end

local M = {}

local function get_marks(bufnr)
  local pos_start = vim.api.nvim_buf_get_mark(bufnr, '[')
  local pos_finish = vim.api.nvim_buf_get_mark(bufnr, ']')
  return pos_start[1], pos_start[2], pos_finish[1], pos_finish[2]
end

---Swaps the node under the cursor with the (left/right) sibling
---@param side string left/right
---@param swap_unnamed? boolean Swap operator to opposite
function M.swap_with(side, swap_unnamed)
  swap_unnamed = swap_unnamed or false

  vim.treesitter.get_parser(0):parse(true)

  local node = vim.treesitter.get_node({ ignore_injections = false })
  if not node then
    return
  end
  local lang = u.get_node_lang(node)
  local fb = settings.fallback[lang] and settings.fallback[lang][node:type()]
    or nil
  local is_fb = fb
      and (type(fb.enable) == 'function' and fb.enable(node) or fb.enable)
    or false

  if fb and is_fb then
    fb.action(node, side, swap_unnamed)
    return
  end

  local siblings = u.get_suitable_siblings(node, side)
  if siblings then
    local replacement = u.swap_siblings_ranges(siblings, swap_unnamed)
    local cursor = u.calc_cursor(replacement, side)

    for i = #replacement, 1, -1 do
      local sr, sc, er, ec = unpack(replacement[i].range)
      vim.api.nvim_buf_set_text(0, sr, sc, er, ec, replacement[i].text)
    end

    pcall(vim.api.nvim_win_set_cursor, 0, cursor)

    u.highlight_node_at_cursor(replacement, side)
  end
end

function M.swap_with_visual(side, swap_unnamed)
  swap_unnamed = swap_unnamed or false

  local parser = vim.treesitter.get_parser(0)
  local root = parser:parse(true)[1]:root()

  local csrow, cscol, cerow, cecol = get_marks(0)

  local node =
    root:named_descendant_for_range(csrow - 1, cscol + 1, cerow - 1, cecol)
  if not node then
    return
  end
  local lang = u.get_node_lang(node)
  local fb = settings.fallback[lang] and settings.fallback[lang][node:type()]
    or nil
  local is_fb = fb
      and (type(fb.enable) == 'function' and fb.enable(node) or fb.enable)
    or false

  if fb and is_fb then
    fb.action(node, side, swap_unnamed)
    return
  end

  local siblings = u.get_suitable_siblings(node, side)
  if siblings then
    local replacement = u.swap_siblings_ranges(siblings, swap_unnamed)
    local cursor = u.calc_cursor(replacement, side)

    for i = #replacement, 1, -1 do
      local sr, sc, er, ec = unpack(replacement[i].range)
      vim.api.nvim_buf_set_text(0, sr, sc, er, ec, replacement[i].text)
    end

    pcall(vim.api.nvim_win_set_cursor, 0, cursor)

    u.highlight_node_at_cursor(replacement, side)
  end
end

return M
