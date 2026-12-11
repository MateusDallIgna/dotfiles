return {
	"WhoIsSethDaniel/mason-tool-installer.nvim",
	dependencies = { "williamboman/mason.nvim" },
	config = function()
		require("mason-tool-installer").setup({
			ensure_installed = {
				"prettier",
				"stylua",
				"black",
				"clang-format",
				"eslint",
				"pylint",
			},
			auto_update = true,
			run_on_start = true,
		})
	end,
}
