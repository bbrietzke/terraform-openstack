# Shared by gitlab.sh.tftpl and gitlab-db.sh.tftpl, which start with a copy of
# this file. Every function is safe to run again.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
disk=/dev/vdb
data=/srv/gitlab

# use_data_volume DIRECTORY...: keeps the given directories on the attached volume
use_data_volume() {
  local dir found=0

  # Terraform attaches the volume shortly after the server starts
  for _ in $(seq 60); do
    [ -b "$disk" ] && break
    sleep 5
  done
  [ -b "$disk" ] || { echo "Data volume $disk was not attached" >&2; exit 1; }

  # Format only a completely blank disk: blkid exits with 2 when it finds nothing
  blkid -p "$disk" || found=$?
  case $found in
    0) ;;
    2) mkfs.ext4 -L gitlab-data "$disk"; udevadm settle ;;
    *) echo "Cannot tell what is on $disk" >&2; exit 1 ;;
  esac

  grep -q '^LABEL=gitlab-data ' /etc/fstab ||
    echo "LABEL=gitlab-data $data ext4 defaults,nofail 0 2" >> /etc/fstab
  mkdir -p "$data"
  mountpoint -q "$data" || mount "$data"

  for dir in "$@"; do
    mkdir -p "$dir" "$data$dir"
    grep -q "^$data$dir " /etc/fstab ||
      echo "$data$dir $dir none bind,nofail,x-systemd.requires-mounts-for=$data 0 0" >> /etc/fstab
    mountpoint -q "$dir" || mount "$dir"
  done

  # Never start GitLab without its data
  mkdir -p /etc/systemd/system/gitlab-runsvdir.service.d
  printf '[Unit]\nRequiresMountsFor=%s\n' "$data $*" > /etc/systemd/system/gitlab-runsvdir.service.d/data.conf
  systemctl daemon-reload
}

# Keeps the SSH host keys, so clients see the same server after a rebuild
keep_ssh_host_keys() {
  if [ -e "$data/ssh/saved" ]; then
    cp -p "$data"/ssh/ssh_host_* /etc/ssh/
    systemctl try-restart ssh
  else
    mkdir -p -m 700 "$data/ssh"
    cp -p /etc/ssh/ssh_host_* "$data/ssh/"
    touch "$data/ssh/saved"
  fi
}

# Fixed IDs, so that file ownership on the volume is right after a rebuild
gitlab_fixed_ids() {
  local id=9001 account
  for account in user postgresql redis web_server prometheus registry; do
    echo "$account['uid'] = $id"
    echo "$account['gid'] = $id"
    id=$((id + 1))
  done
}

install_gitlab_package() {
  local package=gitlab-ce codename
  codename=$(. /etc/os-release && echo "$VERSION_CODENAME")

  apt-get update
  apt-get install -y ca-certificates curl gnupg
  mkdir -p /etc/apt/keyrings
  curl -fsSL --retry 5 https://packages.gitlab.com/gpgkey/gpg.key |
    gpg --dearmor --yes -o /etc/apt/keyrings/gitlab-ce.gpg
  echo "deb [signed-by=/etc/apt/keyrings/gitlab-ce.gpg] https://packages.gitlab.com/gitlab/gitlab-ce/ubuntu/$codename $codename main" \
    > /etc/apt/sources.list.d/gitlab-ce.list
  apt-get update

  # Existing data only works with the version that wrote it, so every package
  # change records the installed version on the volume
  cat > /usr/local/sbin/record-gitlab-version <<'RECORD'
#!/bin/sh
mountpoint -q /srv/gitlab || exit 0
installed=$(dpkg-query -W -f '${db:Status-Status} ${Version}' gitlab-ce 2>/dev/null)
case $installed in
  "installed "*) echo "${installed#installed }" > /srv/gitlab/version ;;
esac
exit 0
RECORD
  chmod 755 /usr/local/sbin/record-gitlab-version

  if [ -s "$data/version" ]; then
    package="gitlab-ce=$(cat "$data/version")"
  fi
  apt-get install -y "$package"
  /usr/local/sbin/record-gitlab-version
  echo 'DPkg::Post-Invoke { "/usr/local/sbin/record-gitlab-version"; };' > /etc/apt/apt.conf.d/90record-gitlab-version
  systemctl daemon-reload
}
