# NixOS apps

## Radicle node

`radicle-node` is a personal seed for the public Radicle repositories you choose.
Use only public repositories. See the [Radicle network protocol advisory](https://radicle.dev/2026/09/23/disclosure-of-vulnerability-in-network-protocol).

### Deploy

On a fresh GhostRack NixOS instance, set `INSTANCE` to the instance name or ID and run:

```sh
ghost nixos deploy "$INSTANCE" --flake-ref github:GhostRack-io/nixos-apps#radicle-node
```

The node listens on TCP port 8776. With a shared IP, forward a public TCP port
to guest port 8776. With a dedicated public IPv4 address, allow TCP 8776.

SSH into the instance as root and get the node ID and status:

```sh
rad-system node status --only nid
systemctl status radicle-node.service
```

From a workstation with a running Radicle node, set `NID` to that node ID,
`HOST` to the public hostname or IPv4 address, and `PORT` to the public port:

```sh
rad node connect "$NID@$HOST:$PORT"
```

To advertise an address for peer discovery, set
`services.radicle.settings.node.externalAddresses` in your fork to a list
containing your public `host:port` and redeploy.

### Choose repositories

The node starts with nothing seeded. Adding a repository by ID does not check
ownership.

On the instance, set `RID` to the public repository's Radicle ID and run:

```sh
rad-system seed --scope followed "$RID"  # Add a repository
rad-system seed                          # List explicit policies
```

The `followed` scope fetches changes from repository delegates and peers you
explicitly follow on the seed. The `all` scope fetches every peer's namespace
for that repository.

To prefer a particular source, connect it to the seed and set `SOURCE_NID` to
the source node's ID. Then run
`rad-system seed --scope followed --from "$SOURCE_NID" "$RID"` on the instance.

Verify the repository on the instance with `rad-system inspect --refs "$RID"`.
Look for the expected branch under the repository delegate's `refs/heads`.
Then run `rad seed --from "$NID" "$RID"` on the connected workstation to fetch
the repository with your seed as the preferred source.

Explicit policies survive restarts and redeploys. To stop seeding a repository,
run this on the instance:

```sh
rad-system unseed "$RID"
```

Existing copies can remain on the instance and on peers.

### Back up the node

Stop `radicle-node.service` for a consistent backup of `/var/lib/radicle`
(repository storage and seeding policies) and `/var/lib/radicle-identity`
(the node's key pair). Keep the private key secure. Restore both directories
with their ownership and permissions before starting the node on a replacement
instance. A new private key gives the node a different ID.
