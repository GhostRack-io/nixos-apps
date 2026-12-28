# NixOS apps

## Radicle node

`radicle-node` is a personal seed for the public Radicle repositories you choose.
Use only public repositories. See the [Radicle network protocol advisory](https://radicle.dev/2026/09/23/disclosure-of-vulnerability-in-network-protocol).

### Deploy

On your workstation, replace `my-seed` with the name or ID of a fresh
GhostRack NixOS instance.

```sh
ghost nixos deploy my-seed --flake-ref github:GhostRack-io/nixos-apps#radicle-node
```

The node listens on TCP port 8776. With a shared IP, forward a public TCP port
to guest port 8776. With a dedicated public IPv4 address, allow TCP 8776.

### Connect to your seed

SSH into the instance as root. Copy the node ID printed by the first command.

```sh
rad-system node status --only nid
systemctl status radicle-node.service
```

On your workstation, make sure your Radicle node is running.
Replace `SEED_NODE_ID` with the seed's ID and
`seed.example.org:8776` with the instance's public address and port.
For a shared IP, use the forwarded public port.

```sh
rad node connect SEED_NODE_ID@seed.example.org:8776
```

To advertise an address for peer discovery, set
`services.radicle.settings.node.externalAddresses` in your fork to a list
containing your public `host:port` and redeploy.

### Seed a public repository

The node starts with nothing seeded. You choose repositories by ID.
The node does not check ownership.

**On your workstation**, run this inside the public Radicle repository you
want to seed. Copy the entire ID, including `rad:`.

```sh
rad inspect --rid
```

**On the instance**, paste the ID you copied in place of the example
`rad:zgTzRmeviDThqizbYJGQr15K4y2U` in each command below.

```sh
rad-system seed --scope followed rad:zgTzRmeviDThqizbYJGQr15K4y2U
```

The `followed` scope fetches changes from repository delegates and peers you
explicitly follow on the seed. The `all` scope fetches every peer's namespace
for that repository.

If the repository is only on your workstation, run `rad node status --only nid`
there. On the instance, use that ID in place of `WORKSTATION_NODE_ID` to
prefer your connected workstation as the source.

```sh
rad-system seed --scope followed --from WORKSTATION_NODE_ID rad:zgTzRmeviDThqizbYJGQr15K4y2U
```

List the seeding policies and check that the expected branch appears under
the delegate's `refs/heads` on the instance.

```sh
rad-system seed
rad-system inspect --refs rad:zgTzRmeviDThqizbYJGQr15K4y2U
```

To prefer your seed when fetching on your workstation, replace
`SEED_NODE_ID` with the ID you copied from the instance.

```sh
rad seed --from SEED_NODE_ID rad:zgTzRmeviDThqizbYJGQr15K4y2U
```

### Stop seeding

Seeding policies survive restarts and redeploys. To stop seeding a repository,
run this on the instance with your repository ID.

```sh
rad-system unseed rad:zgTzRmeviDThqizbYJGQr15K4y2U
```

Existing copies can remain on the instance and on peers.

### Back up the node

Stop `radicle-node.service` for a consistent backup of `/var/lib/radicle`
(repository storage and seeding policies) and `/var/lib/radicle-identity`
(the node's key pair). Keep the private key secure. Restore both directories
with their ownership and permissions before starting the node on a replacement
instance. A new private key gives the node a different ID.
