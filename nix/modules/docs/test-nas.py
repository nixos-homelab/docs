def check_docs():
    with subtest("apps: docs serves the site with the system's values to pods with cluster egress, and no other pod"):
        nas.wait_until_succeeds("k3s kubectl -n docs rollout status deploy/docs --timeout=10s", timeout=600)
        # The Service, as the forgejo subtest does: in the VM Envoy answers every request through a Gateway with 403
        ip = nas.succeed("k3s kubectl -n docs get svc docs -o jsonpath='{.spec.clusterIP}'").strip()
        # awk reads crictl's output to the end: an early exit would kill crictl with SIGPIPE, and pipefail fail the command
        utils = nas.succeed(
            "k3s crictl images | awk '$1 == \"cluster.local/utils\" && !found { print $1 \":\" $2; found = 1 }'"
        ).strip()
        assert utils, "no cluster.local/utils image"
        probe = "trap exit TERM; sleep 600 & wait"
        nas.succeed(
            f"k3s kubectl -n default run docs-probe --image={utils} --image-pull-policy=Never"
            f" --labels=cluster.local/cluster-egress=allow --command -- bash -c '{probe}'"
        )
        nas.succeed(f"k3s kubectl -n default run docs-stranger --image={utils} --image-pull-policy=Never --command -- bash -c '{probe}'")
        nas.wait_until_succeeds(
            "k3s kubectl -n default wait pod/docs-probe pod/docs-stranger --for=condition=Ready --timeout=10s", timeout=120
        )
        # The domain is set on this system, so its row carries the value, marked changed
        page = nas.wait_until_succeeds(
            f"k3s kubectl -n default exec docs-probe -- curl -sf -m 10 http://{ip}:8080/shared/options/workloads/", timeout=60
        )
        row = page[page.index('id="homelab.workloads.domain"'):]
        # Cell values carry break points (<wbr>) at their dots
        row = row[: row.index("</tr>")].replace("<wbr>", "")
        assert "nd-value nd-changed" in row and "example.org" in row, row
        nas.fail(f"k3s kubectl -n default exec docs-stranger -- curl -sf -m 5 http://{ip}:8080/")
        nas.succeed("k3s kubectl -n default delete pod docs-probe docs-stranger --wait=false")
