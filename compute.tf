# ---------------------------------------------------------------------------
# compute: virtual machines on the platform network.
# ---------------------------------------------------------------------------
resource "openstack_compute_keypair_v2" "admin" {
  name       = "terraform-admin"
  public_key = trimspace(file(pathexpand(var.ssh_public_key_file)))
}
