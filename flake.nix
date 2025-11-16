{
  description = "Flake Bimberusa: devshell + Docker + Home Manager + RPi";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-24.05";
    flake-utils.url = "github:numtide/flake-utils";

    home-manager = {
      url = "github:nix-community/home-manager/release-24.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, flake-utils, home-manager, ... }:
    let
      # Wspólny moduł Home Managera dla użytkownika "bimbek"
      homeModule = { config, pkgs, ... }: {
        home.username = "bimbek";
        home.homeDirectory = "/home/bimbek";

        # Podstawowe programy
        home.packages = with pkgs; [
          htop
          btop
          neovim
          ripgrep
          fd
          git
          tree
          jq
          curl
        ];

        programs.zsh.enable = true;

        programs.git.enable = true;

        programs.starship.enable = true;

        programs.direnv = {
          enable = true;
          nix-direnv.enable = true;
        };

        home.sessionVariables = {
          EDITOR = "nvim";
        };

        programs.zsh.shellAliases = {
          ll = "ls -alh";
          gs = "git status";
          gd = "git diff";
          lg = "git log --oneline --graph --decorate";
          dps = "docker ps";
        };

        # Wymagane przez Home Manager (wersja "ABI" twojej konfiguracji)
        home.stateVersion = "24.05";
      };
    in
    flake-utils.lib.eachSystem [ "x86_64-linux" "aarch64-linux" ] (system:
      let
        pkgs = import nixpkgs { inherit system; };
      in {
        # Devshell wspólny dla laptopa (x86_64) i RPi (aarch64)
        devShells.default = pkgs.mkShell {
          packages = with pkgs; [
            git
            tmux
            neovim
            htop
            btop
            curl
            wget
            jq
            tree

            # Docker (klient + demon jeśli chcesz z nixpkgs)
            docker
            docker-compose

            # Narzędzia do Nixa
            nixfmt-rfc-style
            alejandra
          ];

          shellHook = ''
            echo "========================================="
            echo "  Witaj w devshellu Nix (${system})"
            echo "  Masz: git, docker, docker-compose, nvim, htop itd."
            echo "========================================="
          '';
        };

        # Przykładowy pakiet z narzędziami do Pi-hole w Dockerze (szkielet)
        packages.pihole-tools = pkgs.writeShellApplication {
          name = "pihole-tools";
          text = ''
            #!/usr/bin/env bash
            set -euo pipefail

            case "''${1:-}" in
              backup)
                echo "Tu zrobisz backup Pi-hole (wolumen / konfiguracja)."
                ;;
              logs)
                echo "Tu można pokazać logi: docker logs pihole"
                ;;
              restart)
                echo "Tu można zrobić: docker restart pihole"
                ;;
              *)
                echo "Użycie: pihole-tools {backup|logs|restart}"
                ;;
            esac
          '';
        };
      }
    ) // {
      # Home Manager dla dwóch hostów: laptop i Pi5
      homeConfigurations = {
        "bimbek@domowy" = home-manager.lib.homeManagerConfiguration {
          pkgs = import nixpkgs { system = "x86_64-linux"; };
          modules = [ homeModule ];
        };

        "bimbek@pi5" = home-manager.lib.homeManagerConfiguration {
          pkgs = import nixpkgs { system = "aarch64-linux"; };
          modules = [ homeModule ];
        };
      };
    };
}
