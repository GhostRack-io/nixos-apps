{
  name,
  config,
  pkgs,
}:

let
  radicle = config.services.radicle;
  node = config.systemd.services.radicle-node;
  identity = config.systemd.services.radicle-init-identity;
  identityUnit = "radicle-init-identity.service";
  identityPath = "/var/lib/radicle-identity";
  externalAddresses = radicle.settings.node.externalAddresses or [ ];
  bootstrap = builtins.head (pkgs.lib.splitString " " identity.serviceConfig.ExecStart);
  settings = radicle.settings.node;
  inherit (settings) limits;

  variantChecks = {
    radicle-node =
      settings.alias == "personal-seed"
      && settings.seedingPolicy == { default = "block"; }
      && settings.relay == "never"
      && limits.maxOpenFiles == 8192
      && (radicle.settings.preferredSeeds or [ ]) == [ ]
      && (settings.connect or [ ]) == [ ];
    radicle-seed =
      settings.alias == "public-seed"
      && settings.seedingPolicy == {
        default = "allow";
        scope = "all";
      }
      && settings.relay == "always"
      && radicle.settings.preferredSeeds != [ ]
      && builtins.all (seed: builtins.elem seed settings.connect) radicle.settings.preferredSeeds
      && builtins.any (peer: !builtins.elem peer radicle.settings.preferredSeeds) settings.connect
      && limits.maxOpenFiles == 65536
      && limits.connection == {
        inbound = 128;
        outbound = 16;
      }
      && limits.fetchConcurrency == 2
      && settings.workers == 8
      && limits.inventoryRelayInterval == 300
      && limits.routingMaxSize == 500000
      && limits.fetchPackReceive == "500.0 MiB"
      && limits.fetchTimeout == 300
      && node.serviceConfig.Restart == "always"
      && node.serviceConfig.RestartSec == "3"
      && config.services.ghostrack-radicle-node-db.nodeDirectory == "/var/lib/radicle/node"
      && config.systemd.timers.radicle-node-db-save.timerConfig.OnCalendar == "daily"
      && config.systemd.timers.radicle-node-db-save.timerConfig.Persistent;
  };

  requiredPatches = [
    "heartwood-bounded-queues.patch"
    "heartwood-public-repos.patch"
    "heartwood-inventory-relay-interval.patch"
    "heartwood-signed-refs-history-limit.patch"
  ];
  appliedPatches = map (patch: builtins.baseNameOf (toString patch)) radicle.package.patches;

in
assert config.boot.isContainer;
assert config.services.ghostrack-deploy.enable;
assert radicle.enable;
assert radicle.package.version == "1.12.0";
assert radicle.package.drvPath == pkgs.radicle-node.drvPath;
assert builtins.all (patch: builtins.elem patch appliedPatches) requiredPatches;
assert variantChecks.${name};
assert config.nixpkgs.config.permittedInsecurePackages == [ "radicle-node-${radicle.package.version}" ];
assert radicle.node.listenAddress == "0.0.0.0";
assert radicle.node.listenPort == 8776;
assert radicle.node.openFirewall;
assert radicle.settings.node.network == "main";
assert radicle.settings.node.peers.type == "dynamic";
assert builtins.isList externalAddresses;
assert builtins.all (address: builtins.isString address && address != "") externalAddresses;
assert !radicle.httpd.enable;
assert !config.services.nginx.enable;
assert !(config.systemd.services ? radicle-httpd);
assert !(config.systemd.services ? radicle-backfill);
assert !(config.systemd.services ? radicle-search);
assert !(config.systemd.services ? radicle-ci-broker);
assert (config.systemd.services ? radicle-node-db-save) == (name == "radicle-seed");
assert !(config.systemd.services ? meilisearch);
assert node.confinement.enable;
assert builtins.elem identityUnit node.after && builtins.elem identityUnit node.requires;
assert builtins.elem "radicle-node.service" identity.before;
assert identity.serviceConfig.Type == "oneshot";
assert identity.serviceConfig.StateDirectory == "radicle-identity";
assert identity.serviceConfig.StateDirectoryMode == "0700";
assert identity.serviceConfig.UMask == "0077";
assert identity.serviceConfig.PrivateNetwork;
assert radicle.privateKey == "${identityPath}/radicle";
assert radicle.publicKey == "${identityPath}/radicle.pub";
assert builtins.elem "dev.radicle.node.secret:${radicle.privateKey}" node.serviceConfig.LoadCredential;
assert builtins.elem "${radicle.publicKey}:/var/lib/radicle/keys/radicle.pub" node.serviceConfig.BindReadOnlyPaths;
assert builtins.elem "/etc/passwd" node.serviceConfig.BindReadOnlyPaths;
assert builtins.elem "AF_NETLINK" node.serviceConfig.RestrictAddressFamilies;
assert builtins.elem "AF_INET" node.serviceConfig.RestrictAddressFamilies;
assert node.serviceConfig.StateDirectory == [ "radicle" ];
assert builtins.elem "radicle-node" node.serviceConfig.RuntimeDirectory;
assert node.serviceConfig.RuntimeDirectoryPreserve == "yes";
assert node.serviceConfig.ExecStartPre != [ ];
assert node.serviceConfig.LimitNOFILE == radicle.settings.node.limits.maxOpenFiles;
pkgs.runCommand "${name}-check"
  {
    nativeBuildInputs = [
      pkgs.diffutils
      pkgs.openssh
    ];
  }
  ''
    bash ${./test-identity.sh} ${bootstrap}
    touch "$out"
  ''
