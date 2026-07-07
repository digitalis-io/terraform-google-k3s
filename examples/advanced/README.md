# Advanced example

Deploys a production-style HA cluster: 3 control-plane nodes, 5 workers, restricted CIDRs, a custom subnet, and Helm-only tooling. See `main.tf` for the full `module "k3s"` block.

```bash
terraform init
terraform apply \
  -var="project_id=my-gcp-project" \
  -var="ssh_public_key=$(cat ~/.ssh/id_ed25519.pub)"
```
