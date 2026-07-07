# Basic example

Deploys a minimal 3-node cluster (1 server + 2 agents) using default `e2-medium` instances.

```bash
terraform init
terraform apply \
  -var="project_id=my-gcp-project" \
  -var="ssh_public_key=$(cat ~/.ssh/id_ed25519.pub)"
```
