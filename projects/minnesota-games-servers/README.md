# minnesota.games

A [Mastodon](https://github.com/mastodon/mastodon) community for gamers in Minnesota, on its own servers in the OpenStack
project `minnesota-games` (tier `homelab`).

```
visitors -> Cloudflare -> tunnel -> nginx -> Mastodon -> db (PostgreSQL 18)
                                      |              \-> valkey (queues, cache)
                                      \-> files.minnesota.games -> Ceph S3
```

| Server | Flavor | What | Data volume |
|---|---|---|---|
| `mastodon` | c5.xlarge | Mastodon's web, sidekiq and streaming, nginx, cloudflared, in Docker Compose (`/opt/mastodon`) | 10 GB |
| `db` | t3.medium | PostgreSQL 18, nightly backup | 50 GB |
| `valkey` | t3.small | Valkey 9 | 10 GB |

* No port is open to the internet. `mastodon` has a floating IP only for SSH from home; `db` and `valkey` accept only `mastodon`.
* **The domain can never change:** it is part of every member's address (`@name@minnesota.games`).
* `projects/minnesota-games` makes the project, its limits and its network. This folder makes the servers.

## Setup

Steps 2 to 5 don't depend on each other.

1. **The project.** In `projects/minnesota-games`: `terraform init && terraform apply`.

   Then make a credential for it: sign in to `https://console.faultycloud.xyz`, switch to the project `minnesota-games`, and
   create an application credential with the role `member`. Copy its ID and secret, which are only shown once: the
   `clouds.yaml` that the console offers doesn't contain them. Add both to `~/.config/openstack/clouds.yaml` as
   `minnesota-games`, like the entry `brietzke-me`.
2. **The bucket.** On a Ceph host (`os-compute00`):
   ```sh
   sudo radosgw-admin user create --uid=minnesota-games --display-name="minnesota.games" --max-buckets=1
   sudo radosgw-admin quota set --quota-scope=user --uid=minnesota-games --max-size=100G
   sudo radosgw-admin quota enable --quota-scope=user --uid=minnesota-games
   ```
   Create the bucket with that user's keys, and leave it private. Mastodon marks each file public itself:
   ```sh
   AWS_ACCESS_KEY_ID=... AWS_SECRET_ACCESS_KEY=... aws --endpoint-url https://s3.faultycloud.xyz s3 mb s3://minnesota-games-media
   ```
3. **Mail.** Mastodon sends through Cloudflare Email Sending (`smtp.mx.cloudflare.net`, port 465), without a Worker.
   * `minnesota.games` must be listed under Compute > Email Service > Email Sending. Its DNS records were there on 2027-01-01.
   * The account needs **Workers Paid**. On the free plan, mail only reaches addresses verified in Cloudflare, not new members.
   * Create an API token owned by the account, with only the permission Email Sending: Edit. It is `cloudflare_email_token`.
   * New accounts start with a low daily limit, which Cloudflare doesn't publish. Ask for more under Settings > Limits before
     a big announcement. 3,000 messages a month are included, then $0.35 for each 1,000.
4. **The tunnel.** In Cloudflare, create a new tunnel and copy its token. Give it two routes, both to `http://nginx:8080`:
   `minnesota.games` and `files.minnesota.games`. Each one needs a DNS record of type CNAME, proxied, to
   `f549237d-df6d-4ede-bfa3-aa021e654f0b.cfargotunnel.com` (the tunnel's ID). Cloudflare makes it with the route, unless the
   name already has another record.
5. **The backup.** In RustFS on the NAS, create the bucket `backup-minnesota-games` and an access key that can only use that
   bucket, as for `backup-gitlab`. The router already lets the cloud reach the NAS's S3.
6. **The servers.** Copy `terraform.tfvars.example` to `terraform.tfvars`, fill it in, then `terraform init && terraform apply`.
   Follow the installation, which ends with "Mastodon is ready":
   ```sh
   terraform output ssh
   ssh ubuntu@<floating IP> tail -f /var/log/cloud-init-output.log
   ```
7. **Save the keys outside this cloud**, in Bitwarden. Without them the backups are useless:
   ```sh
   terraform output -raw backup_password
   terraform output -json mastodon_secrets
   ```

### Opening the community

On `mastodon`:

1. `sudo tootctl accounts create <name> --email <address> --confirmed --approve --role Owner`. It prints a password. Sign in,
   change it and turn on two-factor authentication.
2. Test mail (Preferences > Account > request a password reset), and upload a picture.
3. In Administration, write the server rules, the privacy policy and the contact address.
4. Run the first backup on `db` and check it: `sudo systemctl start mastodon-backup && sudo mastodon-backup snapshots`.
5. `sudo tootctl settings registrations approved --require-reason`. Everyone who applies has to give a reason, and waits for
   you under Administration > Moderation. The website shows the change after about five minutes.

In Cloudflare, don't use Bot Fight Mode or challenges on this domain: other servers deliver posts to `/inbox` and
`/users/*/inbox`, and can't solve them.

## Everyday tasks

| Task | How |
|---|---|
| Admin commands | `sudo tootctl help` on `mastodon` |
| Logs | `sudo docker compose --project-directory /opt/mastodon logs -f web sidekiq` |
| Change a setting | Put it in `/opt/mastodon/local.env`, then `sudo docker compose --project-directory /opt/mastodon up -d` |
| Upgrade Mastodon | Read the release notes, back up, then `sudo mastodon-upgrade v5.0.5` |
| Space used by uploads | `sudo radosgw-admin user stats --uid=minnesota-games --sync-stats` on a Ceph host |

**Terraform doesn't change running servers.** Edits to `user-data/` and the settings in `terraform.tfvars` only reach a server
that is rebuilt. It keeps its data volume:
```sh
terraform apply -replace='module.mastodon.openstack_compute_instance_v2.this["mastodon"]'
```

## Backup and restore

`db` saves the database to S3 on the NAS every night at 02:30, encrypted, and keeps 7 daily, 4 weekly and 6 monthly copies.

* Up to a day of posts can be lost. Nothing warns you when a backup fails: look at `sudo mastodon-backup snapshots`.
* The NAS is in the same house as the servers: a fire or theft can take both.
* **Uploaded files are not backed up.** They exist only in Ceph.

To restore the last backup, stop Mastodon first (`sudo docker compose --project-directory /opt/mastodon stop web sidekiq
streaming`). This replaces the current database. On `db`, as root (`sudo -i`):
```sh
runuser -u postgres -- createdb -T template0 -O mastodon restored
mastodon-backup dump latest mastodon.dump | runuser -u postgres -- pg_restore --exit-on-error -d restored
runuser -u postgres -- psql -c 'ALTER DATABASE mastodon_production RENAME TO replaced' -c 'ALTER DATABASE restored RENAME TO mastodon_production'
```
Then start Mastodon with `up -d`. When everything works, `DROP DATABASE replaced`.
