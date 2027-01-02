{
	description = "Fish context-aware abbr generator";

	inputs = {
		flake-parts = {
			type = "github";
			owner = "hercules-ci";
			repo = "flake-parts";
			inputs.nixpkgs-lib.follows = "nixpkgs";
		};
		treefmt-nix = {
			type = "github";
			owner = "numtide";
			repo = "treefmt-nix";
			inputs.nixpkgs.follows = "nixpkgs";
		};
		nixpkgs = {
			type = "github";
			owner = "NixOS";
			repo = "nixpkgs";
			ref = "nixos-unstable";
		};
	};

	outputs = inputs @ {flake-parts, ...}:
		flake-parts.lib.mkFlake {inherit inputs;} ({config, ...}: {
				systems = ["x86_64-linux" "aarch64-linux"];
				imports = [
					inputs.treefmt-nix.flakeModule
					flake-parts.flakeModules.modules
				];
				perSystem = {lib, ...}: {
					treefmt.config = {
						projectRootFile = "flake.nix";
						programs =
							lib.attrsets.genAttrs
							[
								# Nix
								"alejandra" # formatting
								"statix" # lint
								"deadnix" # deadcode
								"flake-edit" # autofollow
							]
							(_formatter: {enable = true;});
					};
				};
				flake = {
					modules.nixos.default = {
						config,
						pkgs,
						lib,
						...
					}: {
						console.useXkbConfig = lib.mkDefault true;
						services.xserver.xkb = {
							layout = lib.mkDefault "midnight";
							extraLayouts =
								lib.attrsets.mapAttrs
								(_id: name: {
										description = "English (${name})";
										languages = ["eng"];
										symbolsFile =
											# Types are busted in NixOS—trim them out.
											pkgs.runCommand "${name}_Alt-for-ANSI_layout_without_types" {} ''
                        substitute ${./layouts/${name}/xkb} $out \
                        	--replace-fail 'type= "SHIFT_PRESERVES_LEVEL1",' "" \
                        	--replace-fail 'type= "FOUR_LEVEL_SHIFT_PRESERVE",' ""
                      '';
										typesFile = ./types;
									})
								(let
									shippedLayouts = {
										midnight = "Mid-Night";
										graphene = "Graphene";
									};
									setLayout = config.services.xserver.xkb.layout;
								in {
									${setLayout} =
										lib.mkIf
										(builtins.elem setLayout <| builtins.attrNames shippedLayouts) # only if selected
										shippedLayouts.${setLayout}; # only the one selected
								});
						};
					};
					nixosModules.default.imports = [config.flake.modules.nixos.default];
				};
			});
	nixConfig.extra-experimental-features = ["pipe-operators"];
}
