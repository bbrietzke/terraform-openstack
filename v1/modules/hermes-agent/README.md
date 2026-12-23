# hermes-agent

An Ubuntu server running [Hermes Agent](https://github.com/NousResearch/hermes-agent) (Nous Research, MIT) as a boot-time service. It answers on the messaging platforms you give it tokens for (Telegram, Discord, Slack, ...) and, optionally, on an OpenAI-compatible API. It can be added to any project and network that has a route to the internet.

At first boot the server installs the pinned Hermes release with its own installer, writes its settings, installs the `hermes-gateway` service and waits until it answers. That takes about 10 minutes, or 6 on a rebuild that keeps the data volume; `cloud-init status` says `running` until then. After that:

- systemd restarts the gateway whenever it stops (`Restart=always`), and starts it at boot.
- With the API on, a timer checks `/health` every minute and restarts the gateway after three failures in a row, so a hung gateway does not stay hung.
- Security updates install daily; the server restarts at 04:00 when one needs it.
- Memories, skills, sessions and approved users live on a data volume that survives a rebuild.

```hcl
module "hermes" {
  source = "../v1/modules/hermes-agent"

  # In a project root such as brietzke-me, create it in that project
  providers = { openstack = openstack.project }

  image_name  = "ubuntu-26.04"
  flavor_name = "t3.medium"
  key_pair    = openstack_compute_keypair_v2.admin.name

  network_id = module.brietzke-me-network.network_id
  subnet_id  = module.brietzke-me-network.subnets[0]

  model = {
    provider = "openrouter"
    name     = var.hermes_model # an OpenRouter model ID
  }

  environment = {
    OPENROUTER_API_KEY     = var.openrouter_api_key
    TELEGRAM_BOT_TOKEN     = var.telegram_bot_token
    TELEGRAM_ALLOWED_USERS = "123456789" # your Telegram user ID
  }

  # Optional: let other servers use the API
  api_server = {
    allowed_cidrs = ["10.0.0.0/24"]
  }

  # Optional: SSH through the bastion
  security_group_ids = [module.bastion.from_bastion_security_group_id]
}
```

Put the keys in `terraform.tfvars` as `sensitive` variables, not in the `.tf` files.

## Settings

| Variable | Default | |
|---|---|---|
| `model` | | `provider` (`openrouter`, `anthropic`, `openai-api`, `custom`, ...), `name`, and `base_url` for `custom` |
| `environment` | `{}` | Lines of Hermes's `.env`: provider keys, messaging tokens, allowed users |
| `api_server` | on, port 8642, server only | `enabled`, `port`, `allowed_cidrs`, `allowed_security_group_ids` |
| `terminal_backend` | `local` | `docker` runs the agent's commands in a container per session |
| `install_browser` | `false` | Chromium browser tools |
| `data_volume_size` | `20` | GB; `null` for none |
| `hermes_version` | `v1.0.8` | Release tag |
| `block_metadata` | `true` | Keeps the agent away from the metadata service |
| `instructions` | `null` | The agent's `SOUL.md`: who it is and how it works |
| `managed_config` | `{}` | Settings in `/etc/hermes/config.yaml`, which override the agent's own and only root can change. No secrets |
| `packages`, `scripts` | none | Ubuntu packages, and commands for `/usr/local/bin` |
| `files` | `{}` | Files in the `hermes` home directory, such as credentials for commands: Hermes hides `.env` from the commands it runs |
| `git_repos` | `{}` | Repositories the agent can read in `/srv/hermes`, updated hourly |
| `webhook` | off, port 8644 | `enabled`, `port`, `allowed_cidrs`. Routes go in `managed_config`; the key is the `webhook_secret` output |
| `floating_ip_pool` | `null` | Not needed: messaging and model providers only need outgoing connections |

Useful `environment` keys (Hermes's own names): `OPENROUTER_API_KEY`, `ANTHROPIC_API_KEY`, `OPENAI_API_KEY`; `TELEGRAM_BOT_TOKEN`, `DISCORD_BOT_TOKEN`, `SLACK_BOT_TOKEN` and `SLACK_APP_TOKEN`; `TELEGRAM_ALLOWED_USERS`, `DISCORD_ALLOWED_USERS`, `SLACK_ALLOWED_USERS` or `GATEWAY_ALLOWED_USERS` for all platforms. Strangers are refused unless listed or approved with `hermes pairing approve PLATFORM CODE`; the module refuses `GATEWAY_ALLOW_ALL_USERS=true` and `DISCORD_ALLOW_ALL_USERS=true`.

## Using the API

```sh
terraform output -raw hermes_api_key   # after adding an output for module.hermes.api_key
curl -H "Authorization: Bearer $KEY" http://ADDRESS:8642/v1/models
```

`api_url` gives the base URL for clients such as Open WebUI. It is plain HTTP on the private network; put a TLS proxy in front of it before exposing it any further. `GET /health` needs no key.

## On the server

Hermes runs as the `hermes` user, from `/var/lib/hermes` (the data volume). Its service is `hermes-gateway`; `/etc/hermes/gateway-unit` holds the name the server actually uses.

```sh
sudo journalctl -u hermes-gateway -f          # the agent
sudo journalctl -u hermes-health              # health checks and restarts
sudo -u hermes -H /var/lib/hermes/.local/bin/hermes gateway status --system
sudo -u hermes -H /var/lib/hermes/.local/bin/hermes pairing list
sudo -u hermes -H /var/lib/hermes/.local/bin/hermes doctor
cloud-init status --long                      # did the first boot finish? log: /var/log/cloud-init-output.log
```

`sudo hermes-bootstrap` runs the install again (it skips the `.env` part, whose copy is deleted after first boot).

## Changes and upgrades

Changing the variables does not reconfigure a running server, except for the security group rules (see "Changes to existing servers" in the [compute README](../compute/README.md)). To apply them, or to move to a new `hermes_version`, rebuild it:

```sh
terraform apply -replace='module.hermes.module.server.openstack_compute_instance_v2.this["hermes"]'
```

The data volume is kept and attached to the new server. The install updates the checkout to the new release, `.env` keys set here replace the old ones and other keys stay, and memories, sessions and pairings carry over. Without a data volume the agent starts from nothing.

`hermes update` on the server also works, but the server then runs a different version than `hermes_version` says.

## Security

- **The agent runs commands.** With `local` it has the `hermes` user's access to the server: no sudo, but the internet and everything the server's security groups and network reach. `docker` puts commands in containers; the `hermes` user then controls Docker, which is root on this server. Keep the server in a project and network where that is acceptable.
- **Keys** are in the Terraform state, in OpenStack's copy of the user data, and on the server in `/var/lib/hermes/.hermes/.env` (mode 600). The metadata service serves the user data to anything on the server, so `block_metadata` blocks it for the gateway, its workers and Docker containers. Prefer keys you can rotate and that have a spending limit.
- Hermes asks before running commands it considers dangerous. Sessions from the API are refused those commands (`unattended_mode: deny`, Hermes's default).
- The gateway runs with `NoNewPrivileges` and a read-only `/usr`, `/boot` and `/etc`.
