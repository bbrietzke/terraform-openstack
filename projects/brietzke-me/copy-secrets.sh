#!/usr/bin/env bash
# Copy the secrets that the Argo CD apps use from Bitwarden to secrets.auto.tfvars, for secrets.tf.
# The names come from the ExternalSecrets in the argocd repository. Run it again after a change, then
# terraform apply. Needs bws (cargo install bws --locked) and jq, and asks for a Bitwarden access token
# unless BWS_ACCESS_TOKEN is set.
set -euo pipefail
cd "$(dirname "$0")"

argocd=${ARGOCD_DIR:-../../../argocd-brietzke-me}
out=secrets.auto.tfvars

for tool in bws jq; do
  command -v "$tool" >/dev/null || { echo "$tool is not installed" >&2; exit 1; }
done
# The values must never reach git
git check-ignore -q "$out" || { echo "git doesn't ignore $out: not writing it" >&2; exit 1; }

project=$(sed -nE 's/^ *projectID: *([0-9a-f-]+).*/\1/p' "$argocd"/components/external-secrets/base/cluster-secret-store.yaml)
names=$(grep -rhoE '^[^#]*\bkey: *[a-z0-9-]+/[a-z0-9-]+/[A-Za-z0-9_-]+' "$argocd"/components --include='*.yaml' |
  sed -E 's/.*key: *//' | sort -u | jq -Rn '[inputs]')

if [ -z "${BWS_ACCESS_TOKEN:-}" ]; then
  read -rsp "Bitwarden access token: " BWS_ACCESS_TOKEN </dev/tty
  echo >&2
fi
export BWS_ACCESS_TOKEN
all=$(bws secret list "$project" --output json)

umask 077
tmp=$(mktemp "$out.XXXXXX.tfvars")
trap 'rm -f "$tmp"' EXIT

jq -r --argjson names "$names" '
  def hcl: @json | gsub("\\$\\{"; "$${") | gsub("%\\{"; "%%{");
  . as $all
  | ($names | map(. as $n | select([$all[] | select(.key == $n)] | length != 1))) as $bad
  | if ($bad | length) > 0 then error("missing from Bitwarden, or there twice: " + ($bad | join(", "))) else . end
  | "# Written by copy-secrets.sh. Secret: never commit it.",
    "secrets = {",
    ($names[] as $n | $all[] | select(.key == $n) | "  \($n | hcl) = \(.value | hcl)"),
    "}"
' <<<"$all" >"$tmp"

terraform fmt "$tmp" >/dev/null
mv "$tmp" "$out"
echo "Wrote $(jq length <<<"$names") secrets to $PWD/$out" >&2
