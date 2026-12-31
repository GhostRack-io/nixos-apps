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

### Seed a public repository

You only need SSH access to the instance. The node starts with nothing seeded.
It accepts the repository IDs you choose without checking ownership.

1. Open your public repository in a Radicle explorer and copy its full ID,
   including `rad:`. Another peer must have the repository online for the first fetch.
2. SSH into the instance as root. Replace the example ID below with yours.

```sh
rad-system seed --scope followed rad:zgTzRmeviDThqizbYJGQr15K4y2U
```

The `followed` scope fetches changes from repository delegates and peers you
explicitly follow on the seed. The `all` scope fetches every peer's namespace
for that repository.

List the seeding policies and check that the expected branch appears under
the delegate's `refs/heads` on the instance.

```sh
rad-system seed
rad-system inspect --refs rad:zgTzRmeviDThqizbYJGQr15K4y2U
```

### Stop seeding

Seeding policies survive restarts and redeploys. To stop seeding a repository,
run this on the instance with your repository ID.

```sh
rad-system unseed rad:zgTzRmeviDThqizbYJGQr15K4y2U
```

Existing copies can remain on the instance and on peers.

### Connect a workstation (optional)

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

If the repository is only on your workstation, run `rad inspect --rid` inside
the repository to get its ID and `rad node status --only nid` to get your
workstation’s node ID. On the instance, use that ID in place of `WORKSTATION_NODE_ID` to
prefer your connected workstation as the source.

```sh
rad-system seed --scope followed --from WORKSTATION_NODE_ID rad:zgTzRmeviDThqizbYJGQr15K4y2U
```

To prefer your seed when fetching on your workstation, replace
`SEED_NODE_ID` with the ID you copied from the instance.

```sh
rad seed --from SEED_NODE_ID rad:zgTzRmeviDThqizbYJGQr15K4y2U
```

To advertise an address for peer discovery, set
`services.radicle.settings.node.externalAddresses` in your fork to a list
containing your public `host:port` and redeploy.

### Back up the node

Use the instance’s **Backups** tab to [back up and restore the whole instance](https://docs.ghostrack.io/using/backups/),
including the node’s identity, repositories and seeding policies.

## Radicle Seed

`radicle-seed` follows public repository announcements and relays them to
other peers. Its default policy allows seeding and fetches every peer's
namespace for each repository it seeds. It uses the same patched node and
public seed policy as the GhostRack seed. Fetches depend on what peers have
online and on the seed's limits. The rental follows announcements and has
no scheduled backfill job. Use only public repositories.

The live routing database runs in RAM. Once a day the seed saves a checked
SQLite copy to `/var/lib/radicle/node/node.db.saved` and restores it after a
reboot. Repository data and seeding policies are stored on disk separately.

Choose **Radicle Seed** in an offering or rent from the CLI.

```sh
ghost instance create --offering OFFERING --template radicle-seed --wait
```

The rental installs NixOS and requests its first deployment automatically.
To deploy the configuration to an existing NixOS instance manually, run:

```sh
ghost nixos deploy my-seed --flake-ref github:GhostRack-io/nixos-apps#radicle-seed
```

The node listens on TCP port 8776. With a shared IPv4 address, connect to
its forwarded public TCP port. With a dedicated public IPv4 address,
allow TCP 8776 and connect directly. To advertise an address for peer
discovery, set `services.radicle.settings.node.externalAddresses` in your
fork to a list containing the public `host:port` and redeploy.

```nix
services.radicle.settings.node.externalAddresses = [ "seed.example.org:8776" ];
```

Check the node over SSH.

```sh
rad-system node status
```

Watch disk use, CPU and network traffic as the seed grows. Installation
minimums cover the initial system. Our public seed held 188 GiB of repository
data in December 2026.

You can switch between Radicle Node and Radicle Seed from the instance's
redeploy form. Both templates keep `/var/lib/radicle` and
`/var/lib/radicle-identity`. Repositories, explicit seeding policies and
the node identity carry over, including repositories copied while running
Radicle Seed. Use the instance's **Backups** tab to
[back up or restore the instance](https://docs.ghostrack.io/using/backups/).
