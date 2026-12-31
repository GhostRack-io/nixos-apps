{ lib, pkgs, ... }:

let
  home = "/var/lib/radicle";
  identity = "/var/lib/radicle-identity";
  runtime = "/run/radicle-node";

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

  services.radicle = {
    privateKey = "${identity}/radicle";
    publicKey = "${identity}/radicle.pub";
    node = {
      listenPort = 8776;
      openFirewall = true;
    };
  };

  services.ghostrack-radicle-node-db.nodeDirectory = "${home}/node";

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
      # The live routing database stays in RAM. Repositories and policies stay on disk.
      ExecStartPre = [ (lib.getExe prepareNodeDb) ];
    };
  };
}
