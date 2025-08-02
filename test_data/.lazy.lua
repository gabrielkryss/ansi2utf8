vim.notify("[LazyVim] Loaded project-specific .lazy.lua config", vim.log.levels.INFO)

-- local function toggle_list()
-- 	if vim.opt.list:get() then
-- 		vim.cmd("setlocal nolist")
-- 		vim.b.miniindentscope_disable = true
-- 	else
-- 		vim.cmd("setlocal list")
-- 		vim.b.miniindentscope_disable = false
-- 	end
-- end
--
-- vim.keymap.set("n", "<leader>uil", toggle_list, { desc = "Toggle listchars" })

--  disable autoformat
local set_autoformat = function(pattern, bool_val)
	vim.api.nvim_create_autocmd({ "FileType" }, {
		pattern = pattern,
		callback = function()
			vim.b.autoformat = bool_val
		end,
	})
end
set_autoformat({ "cpp" }, false)
set_autoformat({ "hpp" }, false)
set_autoformat({ "c" }, false)
set_autoformat({ "h" }, false)

vim.opt.encoding = "utf-8" -- internal encoding
vim.opt.fileencoding = "cp1252" -- for writing
vim.opt.fileencodings = { "cp1252", "utf-8", "latin1" } -- for reading

-- Apply encoding settings specifically for C++ and related files
vim.api.nvim_create_autocmd("FileType", {
	pattern = { "cpp", "c", "h", "hpp" },
	callback = function()
		vim.opt_local.fileencoding = "cp1252"
		vim.opt_local.fileencodings = { "cp1252", "utf-8", "latin1" }
	end,
})

-- Visual characters
vim.opt.listchars = {
	tab = "→ ",
	space = "·",
	trail = "•",
	extends = "⟩",
	precedes = "⟨",
}

---@type LazySpec
return {

	-- Core editor defaults
	{
		"LazyVim/LazyVim",
		opts = {
			defaults = {
				expandtab = true,
				tabstop = 4,
				shiftwidth = 4,
				softtabstop = 4,
				fileencoding = "cp1252",
			},
		},
	},

	-- clang-format integration (manual only)
	{
		"stevearc/conform.nvim",
		opts = {
			formatters_by_ft = {
				c = { "clang_format" },
				cpp = { "clang_format" },
			},
			formatters = {
				clang_format = {
					prepend_args = { "--style=file" },
				},
			},
		},
		keys = {
			{
				"<leader>cf",
				function()
					require("conform").format({ async = true, lsp_fallback = true })
				end,
				mode = { "n", "v" },
				desc = "Format C/C++ with clang-format",
			},
		},
	},

	{
		"nvimtools/none-ls.nvim",
		opts = function(_, opts)
			local nls = require("null-ls")
			opts.sources = opts.sources or {}

			-- cppcheck diagnostics
			vim.list_extend(opts.sources, {
				nls.builtins.diagnostics.cppcheck.with({
					args = { "--enable=all", "--inconclusive", "--std=c++20", "$FILENAME" },
				}),
			})

			-- Add custom Klocwork diagnostics
			-- table.insert(
			-- 	opts.sources,
			-- 	nls.register({
			-- 		name = "klocwork",
			-- 		method = nls.methods.DIAGNOSTICS,
			-- 		filetypes = { "c", "cpp" },
			-- 		generator = {
			-- 			command = "kwcheck",
			-- 			args = { "run" },
			-- 			format = "line",
			-- 			to_stdin = false,
			-- 			from_stderr = false,
			-- 			check_exit_code = function(code)
			-- 				return code <= 1
			-- 			end,
			-- 			on_output = function(line, _)
			-- 				-- Example: path/to/file.cpp:123:45: error: Message
			-- 				local file, row, col, severity, message =
			-- 					string.match(line, "([^:]+):(%d+):(%d+):%s*(%a+):%s*(.+)")
			-- 				if file and row and col and message then
			-- 					return {
			-- 						row = tonumber(row),
			-- 						col = tonumber(col),
			-- 						message = message,
			-- 						severity = ({
			-- 							error = 1,
			-- 							warning = 2,
			-- 							info = 3,
			-- 							hint = 4,
			-- 						})[severity:lower()] or 3,
			-- 						source = "klocwork",
			-- 					}
			-- 				end
			-- 			end,
			-- 		},
			-- 	})
			-- )
		end,
	},

	-- -- Debugguing setup
	-- {
	-- 	"mfussenegger/nvim-dap",
	-- 	opts = function(_, _)
	-- 		local dap = require("dap")
	-- 		local mason_registry = require("mason-registry")
	--
	-- 		-- Setup CodeLLDB (installed via Mason)
	-- 		local codelldb = mason_registry.get_package("codelldb")
	-- 		local extension_path = codelldb:get_install_path()
	-- 		local codelldb_path = extension_path .. "/extension/adapter/codelldb"
	--
	-- 		dap.adapters.codelldb = {
	-- 			type = "server",
	-- 			port = "${port}",
	-- 			executable = {
	-- 				command = codelldb_path,
	-- 				args = { "--port", "${port}" },
	-- 			},
	-- 		}
	--
	-- 		-- Setup vsdbg (manually installed)
	-- 		dap.adapters.vsdbg = {
	-- 			type = "executable",
	-- 			command = "C:\\tools\\vsdbg\\vsdbg.exe", -- Adjust if installed elsewhere
	-- 			args = { "--interpreter=vscode" },
	-- 		}
	--
	-- 		-- Shared configuration for both toolchains
	-- 		dap.configurations.cpp = {
	-- 			{
	-- 				name = "Debug with CodeLLDB (Clang)",
	-- 				type = "codelldb",
	-- 				request = "launch",
	-- 				program = function()
	-- 					return vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/build/", "main.exe")
	-- 				end,
	-- 				cwd = "${workspaceFolder}",
	-- 				stopOnEntry = false,
	-- 				args = {},
	-- 			},
	-- 			{
	-- 				name = "Debug with vsdbg (MSVC)",
	-- 				type = "vsdbg",
	-- 				request = "launch",
	-- 				program = function()
	-- 					return vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/build/", "main.exe")
	-- 				end,
	-- 				cwd = "${workspaceFolder}",
	-- 				stopAtEntry = true,
	-- 				args = {},
	-- 			},
	-- 		}
	--
	-- 		dap.configurations.c = dap.configurations.cpp
	-- 	end,
	-- },

	-- LuaSnip: Doxygen-style comment block
	{
		"L3MON4D3/LuaSnip",
		opts = {
			history = true,
			updateevents = "TextChanged,TextChangedI",
		},
		config = function(_, opts)
			local ls = require("luasnip")
			local s = ls.snippet
			local t = ls.text_node
			local i = ls.insert_node
			local fmt = require("luasnip.extras.fmt").fmt

			ls.config.set_config(opts)

			-- Doxygen-style comment block
			ls.add_snippets("cpp", {
				s(
					"doc",
					fmt(
						[[
        //////////////////////////////////////////////////////
        /// {}
        ///
        /// @param[in] {}
        /// @return {}
        //////////////////////////////////////////////////////
      ]],
						{
							i(1, "Function description"),
							i(2, "param"),
							i(3, "return"),
						}
					)
				),
			})

			-- OSI-compliant .cpp file template
			ls.add_snippets("cpp", {
				s("cppfile", {
					t({
						"/***************************************************************************",
						" *",
						" * File: ",
					}),
					i(1, "filename.cpp"),
					t({
						"",
						" * Description: ",
					}),
					i(2, "Module description"),
					t({
						"",
						" * Author: ",
					}),
					i(3, "Your Name"),
					t({
						"",
						" * Date Created: ",
					}),
					i(4, "YYYY-MM-DD"),
					t({
						"",
						" *",
						" ***************************************************************************/",
						"",
						"/*** INCLUDES **************************************************************/",
						"#include <",
					}),
					i(5, "header.hpp"),
					t({
						">",
						"",
						"/*** DEFINES ***************************************************************/",
						"",
						"/*** TYPEDEFS **************************************************************/",
						"",
						"/*** LOCAL GLOBALS *********************************************************/",
						"",
						"/*** LOCAL FUNCTION DECLARATIONS *******************************************/",
						"",
						"/*** LOCAL FUNCTION DEFINITIONS ********************************************/",
						"",
					}),
				}),
			})

			-- OSI-compliant .hpp file template
			ls.add_snippets("hpp", {
				s("hppfile", {
					t({
						"/***************************************************************************",
						" *",
						" * File: ",
					}),
					i(1, "filename.hpp"),
					t({
						"",
						" * Description: ",
					}),
					i(2, "Header description"),
					t({
						"",
						" * Author: ",
					}),
					i(3, "Your Name"),
					t({
						"",
						" * Date Created: ",
					}),
					i(4, "YYYY-MM-DD"),
					t({
						"",
						" *",
						" ***************************************************************************/",
						"",
						"#ifndef ",
					}),
					i(5, "HEADER_GUARD"),
					t({
						"",
						"#define ",
					}),
					i(6, "HEADER_GUARD"),
					t({
						"",
						"/*** INCLUDES **************************************************************/",
						"#include <",
					}),
					i(7, "dependency"),
					t({
						">",
						"",
						"/*** DEFINES ***************************************************************/",
						"",
						"/*** TYPEDEFS **************************************************************/",
						"",
						"/*** FUNCTION DECLARATIONS ************************************************/",
						"",
						"#endif /* ",
					}),
					i(8, "HEADER_GUARD"),
					t({ " */", "" }),
				}),
			})

			-- OSI-compliant .c file template
			ls.add_snippets("c", {
				s("cfile", {
					t({
						"/***************************************************************************",
						" *",
						" * File: ",
					}),
					i(1, "filename.c"),
					t({
						"",
						" * Description: ",
					}),
					i(2, "Module description"),
					t({
						"",
						" * Author: ",
					}),
					i(3, "Your Name"),
					t({
						"",
						" * Date Created: ",
					}),
					i(4, "YYYY-MM-DD"),
					t({
						"",
						" *",
						" ***************************************************************************/",
						"",
						"/*** INCLUDES **************************************************************/",
						"#include <",
					}),
					i(5, "header.h"),
					t({
						">",
						"",
						"/*** DEFINES ***************************************************************/",
						"",
						"/*** TYPEDEFS **************************************************************/",
						"",
						"/*** LOCAL GLOBALS *********************************************************/",
						"",
						"/*** LOCAL FUNCTION DECLARATIONS *******************************************/",
						"",
						"/*** LOCAL FUNCTION DEFINITIONS ********************************************/",
						"",
					}),
				}),
			})

			-- OSI-compliant .h file template
			ls.add_snippets("h", {
				s("hfile", {
					t({
						"/***************************************************************************",
						" *",
						" * File: ",
					}),
					i(1, "filename.h"),
					t({
						"",
						" * Description: ",
					}),
					i(2, "Header description"),
					t({
						"",
						" * Author: ",
					}),
					i(3, "Your Name"),
					t({
						"",
						" * Date Created: ",
					}),
					i(4, "YYYY-MM-DD"),
					t({
						"",
						" *",
						" ***************************************************************************/",
						"",
						"#ifndef ",
					}),
					i(5, "HEADER_GUARD"),
					t({
						"",
						"#define ",
					}),
					i(6, "HEADER_GUARD"),
					t({
						"",
						"/*** INCLUDES **************************************************************/",
						"#include <",
					}),
					i(7, "dependency"),
					t({
						">",
						"",
						"/*** DEFINES ***************************************************************/",
						"",
						"/*** TYPEDEFS **************************************************************/",
						"",
						"/*** FUNCTION DECLARATIONS ************************************************/",
						"",
						"#endif /* ",
					}),
					i(8, "HEADER_GUARD"),
					t({ " */", "" }),
				}),
			})
		end,
	},
}
