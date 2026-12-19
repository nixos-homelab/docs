# Checks of the docs module on a system with shared's modules, set up as shared's manifests check sets one up: its
# manifests and image against the Kubernetes schemas, the cluster site carrying the system's values, and the module
# without the providers it writes to
{
  inputs,
  pkgs,
  lib,
  features,
}:
let
  shared = inputs.homelab-shared.nixosModules;
  system = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      shared.cert-manager
      shared.cluster
      shared.homepage
      shared.k3s
      shared.k8sss
      shared.workloads
    ]
    ++ features
    ++ [
      {
        nixpkgs.hostPlatform = pkgs.stdenv.hostPlatform.system;
        networking.hostName = "docs";
        # k8sss makes the SSH keys of wheel users step-ca admins. The private half of this one is gone
        users.users.admin = {
          isNormalUser = true;
          uid = 1000;
          extraGroups = [ "wheel" ];
          openssh.authorizedKeys.keys = [
            "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIN+kj02ez01d/NBAbS3ybonaf76LMymdbEblV9pHEwZj admin@example.org"
          ];
        };
        homelab.workloads = {
          domain = "example.org";
          acmeProvider = "letsencrypt-staging";
          gatewayClassName = "example";
        };
        homelab.k3s = {
          enable = true;
          dataDir = "/var/lib/rancher/k3s";
        };
        homelab.cert-manager =
          let
            webhook-config = {
              provider = "inwx";
              secretName = "dns-credentials";
            };
          in
          {
            acme-staging-issuer = { inherit webhook-config; };
            acme-production-issuer = { inherit webhook-config; };
          };
        homelab.homepage.enable = true;
        homelab.docs.enable = true;
        homelab.kubernetes.submodules.instances.docs.args.gateway.addresses = [ "10.45.0.9" ];
      }
    ];
  };
  inherit (system.config.homelab.docs) site;
  providers = [
    "alloy"
    "grafana"
    "homepage"
    "loki"
    "mimir"
  ];
  withoutProviders =
    (inputs.nixpkgs.lib.nixosSystem {
      modules =
        [
          shared.cert-manager
          shared.cluster
          shared.k3s
          shared.k8sss
          shared.workloads
        ]
        ++ map (p: inputs.homelab-monitoring.nixosModules."${p}-contract") [
          "alloy"
          "grafana"
          "loki"
          "mimir"
        ]
        ++ features
        ++ [
          inputs.homelab-shared.nixosModules.homepage-contract
          inputs.homelab-shared.lib.checks.fixture
          {
            nixpkgs.hostPlatform = pkgs.stdenv.hostPlatform.system;
            homelab.docs.enable = true;
            homelab.kubernetes.submodules.instances.docs.args.gateway.addresses = [ "10.45.0.9" ];
          }
        ];
    }).config;
  present = lib.filter (p: withoutProviders.homelab.${p}.present) providers;
in
{
  docs-manifests = inputs.homelab-shared.lib.checks.manifests {
    inherit pkgs;
    inherit (system) config;
    name = "docs-manifests";
  };
  # The values of the system on the cluster site: a set option, marked changed, the badge of an enabled section, and
  # no value for an option of a module the system doesn't import
  docs-cluster-site = pkgs.runCommand "docs-cluster-site" { nativeBuildInputs = [ pkgs.python3 ]; } ''
    python3 - ${site} <<'PY'
    import re, sys
    site = sys.argv[1]

    def row(page, name):
        html = open(f"{site}/{page}/index.html").read()
        match = re.search(r'<tr[^>]*id="%s"[^>]*>(.*?)</tr>' % re.escape(name), html, re.S)
        assert match, f"no row for {name} in {page}"
        # Cell values carry break points (<wbr>) at their dots, slashes and dashes
        return match.group(1).replace("<wbr>", "")

    domain = row("shared/options/workloads", "homelab.workloads.domain")
    assert 'nd-value nd-changed' in domain and "example.org" in domain, domain
    k3s = open(f"{site}/shared/options/k3s/index.html").read()
    assert 'nd-badge nd-enabled' in k3s, "no enabled badge on k3s"
    # An option inside an option of a submodule type
    secret = row("shared/options/cert-manager", "homelab.cert-manager.acme-staging-issuer.webhook-config.secretName")
    assert 'nd-value nd-changed' in secret and "dns-credentials" in secret, secret
    # An option of a module the system doesn't import has no value
    sonarr = row("media/options/sonarr", "homelab.sonarr.enable")
    assert '<td class="nd-value">—</td>' in sonarr, sonarr
    print("cluster site checks passed")
    PY
    touch $out
  '';
  # The docs module with the contracts of homepage, Alloy, Grafana, Loki and Mimir and none of their implementations;
  # the PostgreSQL and Redis implementations only where a workload asserts on their presence. The manifests as
  # `docs-manifests` checks them, none of the five present, nothing deployed for Alloy to scrape
  without-providers =
    assert lib.assertMsg (present == [ ]) "Present without an implementation: ${toString present}";
    pkgs.runCommand "without-providers"
      {
        nativeBuildInputs = [ pkgs.yq-go ];
        manifests = inputs.homelab-shared.lib.checks.manifests {
          inherit pkgs;
          config = withoutProviders;
          name = "without-providers";
        };
      }
      ''
        # The cert-manager release serves its metrics whether or not anything scrapes them
        scraped=$(yq e -N '(.items[]? // .)
          | select(.kind == "ServiceMonitor" or .kind == "PodMonitor"
            or (.kind == "Service" and ([.spec.ports[]? | select(.name // "" | test("metrics"))] | length > 0))
            or ([.. | select(tag == "!!map") | select(has("image") and (.name | tag == "!!str"))
              | select(.name | test("exporter"))] | length > 0))
          | (.metadata.namespace // "") + "/" + .kind + "/" + .metadata.name' ${withoutProviders.homelab.cluster.payload}/*.yaml \
          | grep -v '^cert-manager/' || true)
        if [[ -n $scraped ]]; then
          printf "Deployed for Alloy to scrape:\n%s\n" "$scraped" >&2
          exit 1
        fi
        touch $out
      '';
}
