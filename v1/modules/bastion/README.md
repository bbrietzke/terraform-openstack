# bastion

A hardened Ubuntu server with a floating IP, used to reach servers that have none. Optionally also a WireGuard endpoint.

```hcl
module "bastion" {
  source = "./v1/modules/bastion"

  image_name       = "ubuntu-26.04"
  flavor_name      = "t3.micro"
  boot_volume_size = 40
  key_pair         = openstack_compute_keypair_v2.admin.name

  network_id       = module.network.network_id
  subnet_id        = module.network.subnets[0]
  floating_ip_pool = "public"

  ssh_allowed_cidrs       = ["192.168.0.0/16"]
  wireguard_allowed_cidrs = ["192.168.0.0/16"] # leave out for no WireGuard
}

# A server it may reach
module "app" {
  # ...
  security_group_ids = [module.bastion.from_bastion_security_group_id]
}
```

Connect with `ssh -J ubuntu@BASTION ubuntu@SERVER`. The bastion holds no SSH private keys.

For several bastions in one project, give each its own `name`.

Changing these settings does not reconfigure a running bastion, except for the security group rules. See "Changes to existing servers" in the [compute README](../compute/README.md); here the address is `module.NAME.module.server.openstack_compute_instance_v2.this["bastion"]`.

## WireGuard

The module installs WireGuard, turns on IP forwarding and opens UDP 51820. Keys and tunnels are set up by hand, which keeps private keys out of the Terraform state. **Rebuilding the bastion deletes `/etc/wireguard`**, so keep a secure copy of it.

The examples use `10.10.10.0/24` for the tunnel. It must not overlap the private network or the clients' own networks.

1. Create a key pair on each side. Each command prints the public key, which goes in the other side's configuration.

   ```sh
   # Bastion
   sudo bash -c 'umask 077; wg genkey > /etc/wireguard/server.key; wg pubkey < /etc/wireguard/server.key'
   # Client
   (umask 077; wg genkey > ~/wg-client.key); wg pubkey < ~/wg-client.key
   ```

2. On the bastion, create `/etc/wireguard/wg0.conf` with mode 600:

   ```ini
   [Interface]
   Address = 10.10.10.1/24
   ListenPort = 51820
   PrivateKey = <contents of server.key>
   # At least 60 below the MTU of the private network (openstack network show NAME -c mtu)
   MTU = 1380
   # OpenStack drops packets from addresses it did not assign
   PostUp = iptables -t nat -A POSTROUTING -s 10.10.10.0/24 ! -o %i -j MASQUERADE
   PostDown = iptables -t nat -D POSTROUTING -s 10.10.10.0/24 ! -o %i -j MASQUERADE

   # One block per client, each with its own key and address
   [Peer]
   PublicKey = <client public key>
   AllowedIPs = 10.10.10.2/32
   ```

   Start it with `sudo systemctl enable --now wg-quick@wg0`. After adding a client, reload with `sudo bash -c 'wg syncconf wg0 <(wg-quick strip wg0)'`.

3. On the client:

   ```ini
   [Interface]
   Address = 10.10.10.2/32
   PrivateKey = <contents of wg-client.key>
   MTU = 1380

   [Peer]
   PublicKey = <bastion public key>
   Endpoint = <bastion floating IP>:51820
   AllowedIPs = 10.10.10.0/24, <private network CIDR>
   PersistentKeepalive = 25
   ```

4. Test with `ping 10.10.10.1`, and `sudo wg show` on the bastion. Other servers may not answer pings: clients reach only what security groups allow the bastion to reach.
