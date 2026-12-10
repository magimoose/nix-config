{ ...}:
let
	nixvim = import (builtins.fetchGit { 
			url = "https://github.com/nix-community/nixvim";
			ref = "nixos-25.05";
			narHash = "sha256-zEyZ8bMOzXkwpIizl8xtWoP2w2fiZ0bbrIt7DxjQgME=";
		});
in
{
  imports = [ 
		nixvim.homeManagerModules.nixvim
		./opts.nix
		./lsp.nix
		./telescope.nix
		./treesitter.nix
		./neo-tree.nix
		./lualine.nix
		./auto-session.nix
		./auto-pairs.nix
		./auto-tag.nix
		./gitsigns.nix
		./diffview.nix
		./surround.nix
	];
  programs.nixvim = {
    enable = true;
    defaultEditor = true;
		viAlias = true;

		globals.mapleader = " ";
		plugins.web-devicons.enable = true;

		colorschemes.gruvbox = {
			enable = true;
			settings = {
				contrast = "hard";
				transparent_mode = false;
				bold = true;
				italic = {
					strings = true;
					emphasis = true;
					comments = true;
					operators = false;
				};
			};
		};
	};
}
