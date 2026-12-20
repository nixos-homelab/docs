# NixOS Homelab

This is the documentation for NixOS Homelab. It is still a WIP.

The published site is at <https://nixos-homelab.github.io/>.

## Setup

```nix
{
  inputs = {
    ...
    homelab-docs = {
      url = "github:nixos-homelab/docs";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    ...
  };
}
```

The `docs` module serves the site with the current value of each option of the host at `docs.<domain>`. A host sets
what [the setup of shared](https://github.com/nixos-homelab/shared#setup) names, and imports it:

```nix
{ inputs, ... }:
{
  imports = [ inputs.homelab-docs.nixosModules.docs ];
}
```

Importing a module turns its workload on; `homelab.<name>.enable = false` turns it off.
