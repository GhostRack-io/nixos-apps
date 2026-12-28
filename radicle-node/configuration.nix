{ lib, pkgs, ... }:

let
  home = "/var/lib/radicle";
  identity = "/var/lib/radicle-identity";
  runtime = "/run/radicle-node";
  maxOpenFiles = 8192;

  initIdentity = pkgs.writeShellApplication {
    name = "radicle-init-identity";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.openssh
    ];
    text = builtins.readFile ./init-identity.sh;
  };

  prepareNodeDb = pkgs.writeShellApplication {
    name = "radicle-prepare-node-db";
    runtimeInputs = [ pkgs.coreutils ];
    text = ''
      db="${home}/node/node.db"
      target="${runtime}/node.db"
      mkdir -p "${home}/node"
      if [[ -L "$db" && "$(readlink "$db")" == "$target" ]]; then
        exit 0
      fi
      if [[ -e "$db" || -L "$db" ]]; then
        printf 'Refusing to replace an existing Radicle node database: %s\n' "$db" >&2
        exit 1
      fi
      ln -sT "$target" "$db"
    '';
  };
in
{
  system.stateVersion = "26.11";

  # The protocol advisory applies to private repositories. Seed public ones only.
  nixpkgs.config.permittedInsecurePackages = [ "radicle-node-1.11.0" ];

  services.radicle = {
    enable = true;
    privateKey = "${identity}/radicle";
    publicKey = "${identity}/radicle.pub";
    node = {
      listenAddress = "0.0.0.0";
      listenPort = 8776;
      openFirewall = true;
    };
    settings.node = {
      alias = "personal-seed";
      network = "main";
      peers.type = "dynamic";
      relay = "never";
      limits = { inherit maxOpenFiles; };
      seedingPolicy.default = "block";
    };
  };

  systemd.services.radicle-init-identity = {
    description = "Prepare the Radicle node identity";
    before = [ "radicle-node.service" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${lib.getExe initIdentity} ${identity} ${home}";
      StateDirectory = "radicle-identity";
      StateDirectoryMode = "0700";
      UMask = "0077";
      NoNewPrivileges = true;
      PrivateDevices = true;
      PrivateNetwork = true;
      PrivateTmp = true;
      ProtectHome = true;
      ProtectSystem = "strict";
      RestrictAddressFamilies = [ "AF_UNIX" ];
    };
  };

  systemd.services.radicle-node = {
    after = [ "radicle-init-identity.service" ];
    requires = [ "radicle-init-identity.service" ];
    serviceConfig = {
      # ssh looks up the node's user inside the confined service.
      BindReadOnlyPaths = [ "/etc/passwd" ];
      # The node asks the kernel for a route before it dials an address.
      # Without this it can retry an unreachable IPv6 address without pause.
      RestrictAddressFamilies = [ "AF_NETLINK" ];
      LimitNOFILE = maxOpenFiles;
      RuntimeDirectory = [ "radicle-node" ];
      RuntimeDirectoryPreserve = "yes";
      # Routing and peer data are rebuilt. Repository state and policies stay on disk.
      ExecStartPre = [ (lib.getExe prepareNodeDb) ];
    };
  };
}
