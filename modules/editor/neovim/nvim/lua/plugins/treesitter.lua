return {
  "nvim-treesitter/nvim-treesitter",
  -- master は Neovim 0.12 の treesitter API と非互換でハイライト時にエラーになる
  branch = "main",
  lazy = false,
  build = ":TSUpdate",
  config = function()
    local function start(buf)
      if pcall(vim.treesitter.start, buf) then
        vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
      end
    end
    vim.api.nvim_create_autocmd("FileType", {
      callback = function(args)
        start(args.buf)
      end,
    })
    -- install は非同期なので、完了前に開いた buffer には完了後に start し直す
    require("nvim-treesitter")
      .install({ "lua", "vim", "vimdoc", "rust", "go", "bash", "nix", "typescript", "python", "json", "yaml", "toml" })
      :await(vim.schedule_wrap(function()
        for _, buf in ipairs(vim.api.nvim_list_bufs()) do
          if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].filetype ~= "" and not vim.b[buf].ts_highlight then
            start(buf)
          end
        end
      end))
  end,
}
