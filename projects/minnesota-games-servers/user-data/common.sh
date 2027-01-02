# Shared by the three server scripts, which start with a copy of this file.
# Every function is safe to run again.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
disk=/dev/vdb
data=/srv/data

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
    2) mkfs.ext4 -L data "$disk"; udevadm settle ;;
    *) echo "Cannot tell what is on $disk" >&2; exit 1 ;;
  esac

  grep -q '^LABEL=data ' /etc/fstab ||
    echo "LABEL=data $data ext4 defaults,nofail 0 2" >> /etc/fstab
  mkdir -p "$data"
  mountpoint -q "$data" || mount "$data"

  for dir in "$@"; do
    mkdir -p "$dir" "$data$dir"
    grep -q "^$data$dir " /etc/fstab ||
      echo "$data$dir $dir none bind,nofail,x-systemd.requires-mounts-for=$data 0 0" >> /etc/fstab
    mountpoint -q "$dir" || mount "$dir"
  done
  systemctl daemon-reload
}

# needs_data SERVICE DIRECTORY...: never start the service without its data
needs_data() {
  local service=$1
  shift
  mkdir -p "/etc/systemd/system/$service.d"
  printf '[Unit]\nRequiresMountsFor=%s\n' "$*" > "/etc/systemd/system/$service.d/data.conf"
  systemctl daemon-reload
}

# fixed_user NAME ID HOME: the package would pick any free ID, and file ownership on
# the volume would be wrong after a rebuild. ID must be below 1000: systemd deletes the
# shared memory of other users when they log out, which breaks a running PostgreSQL.
fixed_user() {
  getent group "$1" > /dev/null || groupadd --system --gid "$2" "$1"
  getent passwd "$1" > /dev/null ||
    useradd --system --uid "$2" --gid "$1" --home-dir "$3" --no-create-home --shell /bin/bash "$1"
  [ "$(id -u "$1")" = "$2" ] || { echo "User $1 does not have ID $2" >&2; exit 1; }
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

# install_packages PACKAGE...: installing can also upgrade systemd, which then restarts
# itself. Commands in that moment fail, so wait until it answers again.
install_packages() {
  apt-get install -y "$@"
  for _ in $(seq 30); do
    systemctl daemon-reload 2> /dev/null && systemctl list-jobs > /dev/null 2>&1 && return
    sleep 1
  done
  echo "systemd does not answer" >&2
  exit 1
}
