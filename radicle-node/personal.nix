{
  services.ghostrack-radicle-node.enable = true;
  services.radicle.settings.node = {
    alias = "personal-seed";
    relay = "never";
    limits.maxOpenFiles = 8192;
    seedingPolicy.default = "block";
  };
}
