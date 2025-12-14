locals {
  user_data = <<-EOT
    #!/bin/bash
    set -euo pipefail

    echo "Bootstrap starting"
    # curl -fsSL https://${var.bootstrap_repo_domain}/repo/install.sh | bash
    systemctl restart myapp || true
  EOT
}

