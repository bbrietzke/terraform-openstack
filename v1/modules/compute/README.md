# compute

One or more identical Linux or Windows servers, each with its own port and, optionally, a floating IP and data volumes.

## User data

`user_data` runs once, on first boot. Its **first line** decides how it is run. The plan fails if that line is not one of these, because the server would otherwise ignore the script without an error.

| | Linux (cloud-init) | Windows (cloudbase-init) |
|---|---|---|
| Script | `#!/bin/bash` | `#ps1_sysnative` (64-bit PowerShell), `#ps1_x86`, `rem cmd`, `<powershell>` |
| Declarative | `#cloud-config` | `#cloud-config` (only some modules, such as `write_files`, `runcmd`, `users`, `set_hostname`) |
| Several parts | `Content-Type: multipart/...` | `Content-Type: multipart/...` |

```hcl
# Linux
user_data = file("${path.module}/user-data/web.yaml")

# Windows
user_data = <<-EOT
  #ps1_sysnative
  New-Item -ItemType Directory -Force C:\app
EOT

# Scripts with values filled in
user_data = templatefile("${path.module}/user-data/web.sh.tftpl", { domain = "example.com" })
```

To run several scripts on one server, combine them with the `cloudinit_config` data source of the `hashicorp/cloudinit` provider, with `gzip = false` and `base64_encode = false`. That works for both systems.

- **Logs:** `/var/log/cloud-init-output.log` on Linux, `cloudbase-init.log` in the cloudbase-init `log` directory on Windows.
- **Limit:** 64 KB after base64 encoding.
- **Secrets:** anything on the server can read its user data from the metadata service, and it is kept in OpenStack. Prefer tokens you can rotate.

## Changes to existing servers

Editing `user_data`, or a newer image build, does **not** touch servers that already exist. Rebuild one on purpose with:

```sh
terraform apply -replace='module.NAME.openstack_compute_instance_v2.this["SERVER"]'
```

That erases its boot disk. `data_volumes` are kept, so put anything worth keeping there.
