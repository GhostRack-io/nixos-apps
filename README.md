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
