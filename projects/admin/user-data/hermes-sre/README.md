# hermes-sre

[Hermes Agent](https://github.com/NousResearch/hermes-agent) on a VM in the admin project. It diagnoses problems with the OpenStack cloud and reports them in one Discord channel. It is separate from the personal agent in Kubernetes. Terraform: `hermes-sre.tf`, on the [hermes-agent module](../../../../modules/v1/hermes-agent/README.md).

## Set up

1. **Discord:** at https://discord.com/developers/applications create an application, and under Bot turn on **Message Content Intent** and copy the token. Under OAuth2 > URL Generator pick `bot` and `applications.commands` with View Channels, Send Messages, Create Public Threads, Send Messages in Threads, Read Message History and Add Reactions, and open the URL to add it to your server. Use a private channel: reports describe the cloud's weak spots. With Settings > Advanced > Developer Mode on, right-click the channel and yourself to copy their IDs.
2. **Grafana:** Administration > Users and access > Service accounts: add `hermes-sre` with the role **Viewer**, and create a token.
3. **GitHub:** `ssh-keygen -t ed25519 -N '' -C hermes-sre -f hermes-sre-deploy`, then add the `.pub` file under Settings > Deploy keys of `faultycloud-openstack`, **without** write access. Delete both files once the key is in `terraform.tfvars`.
4. **OpenStack:** an application credential with the role `admin` that only allows reading, from `access-rules.json`. Create it with a password login (`/root/openrc` in the utility container), because an application credential can't create another one:
   ```sh
   openstack application credential create --role admin --restricted --access-rules access-rules.json hermes-sre
   ```
   It stops working if its user is removed or changes its password.
5. **terraform.tfvars:** the `hermes-sre` values in `terraform.tfvars.example`, then `terraform apply`. The first boot takes over 10 minutes.
6. **Check it** on the server, before connecting alerts. Every line must say `ok`:
   ```sh
   ssh ubuntu@FLOATING_IP   # terraform output hermes_sre
   cloud-init status --wait
   sudo -u hermes -H sre-selftest
   ```
   If a "refuses writes" line fails, stop the server: that service ignores the read-only limit, and the credential has the admin role.
7. **Alertmanager:** in `faultycloud-openstack`, add this to `inventory/group_vars/all/secrets.yml` and run `make monitoring`. The URL and key come from `terraform output hermes_sre` and `terraform output -raw hermes_sre_webhook_secret`.
   ```yaml
   alertmanager_receivers:
     - name: hermes-sre
       webhook_configs:
         - url: http://FLOATING_IP:8644/webhooks/alertmanager
           send_resolved: true
           http_config:
             http_headers:
               X-Gitlab-Token: {secrets: ["WEBHOOK_SECRET"]}
   ```

Ask it something by writing in the channel, without a mention. It answers in a thread, where you can go on.

**Volumes:** Cinder only accepts this credential because `user_variables.yml` in `faultycloud-openstack` sets its `service_type` to `block-storage`.

It reads Prometheus, Alertmanager and Grafana through `*.faultycloud.xyz` on the console's address, which the router lets the cloud reach. Its model is Ollama on 192.168.1.17, which has a router rule of its own.

## What limits it

| Limit | Enforced by |
|---|---|
| OpenStack: only `GET`, only Nova, Neutron, Cinder, Glance, Placement and a few Keystone lists | Keystone access rules, checked by each service |
| No SSH to the hosts | It has no key |
| Risky commands need a click in Discord; during an alert they are refused | `/etc/hermes/config.yaml`, which only root can change |
| Only listed users, in one channel | Hermes |
| No silencing alerts, no changes through Grafana's Loki access | **Its instructions only**: Alertmanager and Loki have no login of their own |

- **It can read other servers' user data**, which includes passwords, such as GitLab's. Its instructions forbid it, but nothing else prevents it.
- **Logs can contain text written by strangers**, such as user names in failed SSH logins, and could try to steer it. It has a shell and internet access, so treat what it can read as what could leak.
- **It runs on the cloud it watches.** If the controller, Ceph or its compute node is down, so may it be. Keep another way to hear about outages.

## Changes

`SOUL.md` holds its instructions, and the other files here are its commands. A running server does not pick up changes: rebuild it with the command at the top of `hermes-sre.tf`. Its memory and sessions are kept.
