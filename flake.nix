{
  description = "homelab-docs";
  # The module repos share shared's versions of what they have in common, so two of them can't bring
  # two copies of one module into the same evaluation
  inputs = {
    systems.url = "github:nix-systems/default-linux";
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    import-tree.url = "github:denful/import-tree";
    devshell = {
      url = "github:numtide/devshell";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    docs = {
      url = "github:andsens/nix-docs";
      inputs.systems.follows = "systems";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
    };
    homelab-shared = {
      url = "github:nixos-homelab/shared";
      inputs.systems.follows = "systems";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
      inputs.docs.follows = "docs";
      inputs.import-tree.follows = "import-tree";
      inputs.homelab-monitoring.follows = "homelab-monitoring";
      inputs.homelab-networking.follows = "homelab-networking";
      inputs.kubenix.inputs.devshell.follows = "devshell";
    };
    homelab-storage = {
      url = "github:nixos-homelab/storage";
      inputs.systems.follows = "systems";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
      inputs.docs.follows = "docs";
      inputs.import-tree.follows = "import-tree";
      inputs.homelab-shared.follows = "homelab-shared";
      inputs.kube-generators.follows = "homelab-shared/kube-generators";
      inputs.setup-secrets.follows = "homelab-shared/setup-secrets";
      inputs.homelab-monitoring.follows = "homelab-monitoring";
    };
    homelab-media = {
      url = "github:nixos-homelab/media";
      inputs.systems.follows = "systems";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
      inputs.docs.follows = "docs";
      inputs.import-tree.follows = "import-tree";
      inputs.homelab-shared.follows = "homelab-shared";
      inputs.homelab-storage.follows = "homelab-storage";
      inputs.kube-generators.follows = "homelab-shared/kube-generators";
      inputs.setup-secrets.follows = "homelab-shared/setup-secrets";
      inputs.homelab-networking.follows = "homelab-networking";
      inputs.homelab-monitoring.follows = "homelab-monitoring";
    };
    homelab-monitoring = {
      url = "github:nixos-homelab/monitoring";
      inputs.systems.follows = "systems";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
      inputs.docs.follows = "docs";
      inputs.import-tree.follows = "import-tree";
      inputs.homelab-shared.follows = "homelab-shared";
      inputs.homelab-storage.follows = "homelab-storage";
      inputs.kube-generators.follows = "homelab-shared/kube-generators";
      inputs.setup-secrets.follows = "homelab-shared/setup-secrets";
      inputs.homelab-development.follows = "homelab-development";
    };
    homelab-finance = {
      url = "github:nixos-homelab/finance";
      inputs.systems.follows = "systems";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
      inputs.docs.follows = "docs";
      inputs.import-tree.follows = "import-tree";
      inputs.homelab-shared.follows = "homelab-shared";
      inputs.homelab-storage.follows = "homelab-storage";
      inputs.kube-generators.follows = "homelab-shared/kube-generators";
      inputs.setup-secrets.follows = "homelab-shared/setup-secrets";
      inputs.homelab-monitoring.follows = "homelab-monitoring";
      inputs.homelab-development.follows = "homelab-development";
    };
    homelab-networking = {
      url = "github:nixos-homelab/networking";
      inputs.systems.follows = "systems";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
      inputs.docs.follows = "docs";
      inputs.import-tree.follows = "import-tree";
      inputs.homelab-shared.follows = "homelab-shared";
      inputs.kube-generators.follows = "homelab-shared/kube-generators";
      inputs.setup-secrets.follows = "homelab-shared/setup-secrets";
      inputs.homelab-monitoring.follows = "homelab-monitoring";
    };
    homelab-personal = {
      url = "github:nixos-homelab/personal";
      inputs.systems.follows = "systems";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
      inputs.docs.follows = "docs";
      inputs.import-tree.follows = "import-tree";
      inputs.homelab-shared.follows = "homelab-shared";
      inputs.homelab-storage.follows = "homelab-storage";
      inputs.kube-generators.follows = "homelab-shared/kube-generators";
      inputs.setup-secrets.follows = "homelab-shared/setup-secrets";
      inputs.homelab-monitoring.follows = "homelab-monitoring";
    };
    homelab-development = {
      url = "github:nixos-homelab/development";
      inputs.systems.follows = "systems";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
      inputs.docs.follows = "docs";
      inputs.import-tree.follows = "import-tree";
      inputs.homelab-shared.follows = "homelab-shared";
      inputs.homelab-storage.follows = "homelab-storage";
      inputs.homelab-monitoring.follows = "homelab-monitoring";
      inputs.kube-generators.follows = "homelab-shared/kube-generators";
      inputs.setup-secrets.follows = "homelab-shared/setup-secrets";
    };
  };

  outputs =
    {
      systems,
      flake-parts,
      nixpkgs,
      ...
    }@inputs:
    flake-parts.lib.mkFlake { inherit inputs; } (
      {
        config,
        self,
        inputs,
        lib,
        ...
      }:
      let
        features = lib.attrValues config.homelab.features;
      in
      {
        imports = [
          inputs.devshell.flakeModule
          ./nix/features.nix
          (inputs.import-tree ./nix/modules)
        ];
        systems = import systems;
        flake =
          let
            modules = {
              inherit (inputs)
                homelab-shared
                homelab-storage
                homelab-media
                homelab-monitoring
                homelab-finance
                homelab-networking
                homelab-personal
                homelab-development
                ;
            };
          in
          {
            lib = {
              /**
                The site: its mkdocs.yml (`config`) and the site built strict from it (`site`). `values` (option name
                to `{ value; changed; }`) adds the current values, `siteUrl` is where it is served.
              */
              site =
                {
                  pkgs,
                  values ? null,
                  siteUrl ? "https://nixos-homelab.github.io/",
                }:
                let
                  python = pkgs.python3.withPackages (p: [
                    p.mkdocs
                    p.mkdocs-material
                  ]);
                  config = pkgs.callPackage ./nix/packages/config {
                    docsLib = inputs.docs.lib;
                    inherit modules values;
                    additionalSettings = {
                      site_author = "Anders Ingemann";
                      site_url = siteUrl;
                      remote_branch = "main";
                    };
                  };
                in
                {
                  inherit config;
                  mkdocs = "${python}/bin/mkdocs";
                  site = pkgs.runCommand "site" { } ''
                    ${python}/bin/mkdocs build --strict --config-file ${config} --site-dir "$out"
                  '';
                };
              /**
                The options the site shows, by name, as `optionsNix` entries (`loc`, `type`, ...), from every repo's
                `options-docs`.
              */
              options =
                system:
                lib.foldl' (
                  acc: module:
                  let
                    docs = module.packages.${system}.options-docs or null;
                  in
                  if docs == null then
                    acc
                  else if docs ? prefixGroups then
                    lib.foldl' (a: group: a // group.nix) acc (lib.attrValues docs.prefixGroups)
                  else
                    acc // docs.nix
                ) { } (lib.attrValues modules);
            };
          };
        perSystem =
          {
            system,
            pkgs,
            lib,
            config,
            ...
          }:
          let
            inherit (self.lib.site { inherit pkgs; }) mkdocs;
          in
          {
            # Dead Nix code. Pattern names stay: modules take { config, lib, pkgs, ... } whether they use them or not
            checks = {
              deadnix = pkgs.runCommand "deadnix" { nativeBuildInputs = [ pkgs.deadnix ]; } ''
                deadnix --fail --no-lambda-pattern-names ${self}
                touch $out
              '';
              formatting = pkgs.runCommand "formatting" { nativeBuildInputs = [ pkgs.nixfmt ]; } ''
                find ${self} -name '*.nix' -exec nixfmt --check {} +
                touch $out
              '';
              # One lock node per homelab repo
              flake-lock = inputs.homelab-shared.lib.checks.flakeLock {
                inherit pkgs;
                lockFile = ./flake.lock;
              };
              # The follows that flake-edit derives from the lock
              flake-follows = inputs.homelab-shared.lib.checks.flakeFollows {
                inherit pkgs;
                flake = ./flake.nix;
                lockFile = ./flake.lock;
              };
              # The site, built strict: broken links and missing pages fail the check
              site = config.packages.site;
              # Each workload feature evaluates with k3s and the host module of shared, and nothing else
              alone = inputs.homelab-shared.lib.checks.alone {
                inherit pkgs;
                features = lib.getAttrs [ "docs" ] self.nixosModules;
              };
            }
            // import ./nix/tests {
              inherit
                inputs
                pkgs
                lib
                features
                ;
            };
            devshells = {
              default = {
                motd = "";
                commands = [
                  {
                    help = "Update flakes using local working copies";
                    name = "update-flakes";
                    command = ''
                      [[ $# -gt 0 ]] || { printf "Usage: update-flakes FLAKE...\n" >&2; exit 1; }
                      update_flakes=("$@")
                      args=()
                      for flake in "''${update_flakes[@]}"; do
                        args+=(--override-input "$flake" "git+file://$PWD/../$flake" "$flake")
                      done
                      exec ${lib.getExe pkgs.nix} flake update --allow-dirty-locks "''${args[@]}"
                    '';
                  }
                  {
                    help = "Run mkdocs";
                    name = "mkdocs";
                    command = ''
                      nix build '${./.}#config' -o mkdocs.yml
                      ${mkdocs} "$@"
                    '';
                  }
                ];
              };
            };
            apps.mkdocs = {
              type = "app";
              program = mkdocs;
              meta.description = "mkdocs with the Material theme";
            };
            packages = {
              inherit (self.lib.site { inherit pkgs; }) config site;
            };
          };
      }
    );
}
