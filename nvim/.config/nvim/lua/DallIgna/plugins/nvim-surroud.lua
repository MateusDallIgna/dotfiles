return {

	"echasnovski/mini.surround",
	version = "*",
	config = function()
		require("mini.surround").setup({
			custom_surroundings = nil,

			highlight_duration = 500,

			mappings = {
				add = "<leader>sa",
				delete = "<leader>sd",
				find = "<leader>sf",
				find_left = "<leader>sF",
				highlight = "<leader>sh",
				replace = "<leader>sr",
				update_n_lines = "<leader>sn",

				suffix_last = "l",
				suffix_next = "n",
			},

			n_lines = 20,

			respect_selection_type = false,

			search_method = "cover",

			silent = false,
		})
	end,
}
