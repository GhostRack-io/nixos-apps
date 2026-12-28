{ config, pkgs }:

let
  radicle = config.services.radicle;
  node = config.systemd.services.radicle-node;
  identity = config.systemd.services.radicle-init-identity;
  identityUnit = "radicle-init-identity.service";
  identityPath = "/var/lib/radicle-identity";
  externalAddresses = radicle.settings.node.externalAddresses or [ ];
  bootstrap = builtins.head (pkgs.lib.splitString " " identity.serviceConfig.ExecStart);
in
assert config.boot.isContainer;
assert config.services.ghostrack-deploy.enable;
assert radicle.enable;
assert radicle.package.version == "1.11.0";
assert config.nixpkgs.config.permittedInsecurePackages == [ "radicle-node-1.11.0" ];
assert radicle.node.listenAddress == "0.0.0.0";
assert radicle.node.listenPort == 8776;
assert radicle.node.openFirewall;
assert radicle.settings.node.seedingPolicy == { default = "block"; };
assert radicle.settings.node.relay == "never";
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
pkgs.runCommand "radicle-node-check"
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
