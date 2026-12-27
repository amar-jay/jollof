-- jollof: yazi as Neovim's file picker (Space f y at the current file, Space f Y at the cwd).
return {
  {
    "mikavilpas/yazi.nvim",
    event = "VeryLazy",
    dependencies = { "nvim-lua/plenary.nvim" },
    keys = {
      { "<leader>fy", "<cmd>Yazi<cr>", mode = { "n", "v" }, desc = "Yazi (current file)" },
      { "<leader>fY", "<cmd>Yazi cwd<cr>", desc = "Yazi (cwd)" },
    },
    opts = { open_for_directories = false, floating_window_scaling_factor = 0.85, yazi_floating_window_border = "rounded" },
  },
}
