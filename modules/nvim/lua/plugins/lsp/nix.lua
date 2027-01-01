if vim.fn.executable("nixd") == 1 then
	vim.lsp.enable("nixd")
end

if vim.fn.executable("nib") == 1 then
	vim.lsp.config("nib", {
		cmd = { "nib", "lsp" },
		filetypes = { "nix" },
		root_markers = { ".nib.toml", ".nib", "flake.nix", ".git" },
		settings = {
			nib = {
				configuration = {
					lint = { ignore = { "unused-with", "manual-inherit-from" } },
				},
			},
		},
		on_attach = function(client, bufnr)
			if client.server_capabilities.inlayHintProvider then
				vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
			end
		end,
	})
	vim.lsp.enable("nib")
end
