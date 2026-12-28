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

On the instance, set `RID` to the public repository's Radicle ID and run:

```sh
rad-system seed --scope followed "$RID"  # Add a repository
rad-system seed                          # List explicit policies
rad-system unseed "$RID"                 # Stop serving a repository
```

The repository ID selects what to seed. The `followed` scope fetches changes
from repository delegates and peers you explicitly follow on the seed. The
`all` scope fetches every peer's namespace for that repository.

If the seed needs a specific source for a new repository, connect the source
node to the seed first, or connect to the source from the seed. Then run
`rad-system seed --scope followed --from "$SOURCE_NID" "$RID"` on the instance.
After the seed has fetched it, run `rad seed --from "$NID" "$RID"` on the
connected workstation to fetch a copy from your seed.

Explicit policies survive restarts and redeploys. Removing a policy stops
seeding that repository. Existing copies can remain on the instance and on
peers.

### Back up the node

Stop `radicle-node.service` for a consistent backup of `/var/lib/radicle`
(repository storage and seeding policies) and `/var/lib/radicle-identity`
(the node's key pair). Keep the private key secure. Restore both directories
with their ownership and permissions before starting the node on a replacement
instance. A new private key gives the node a different ID.
