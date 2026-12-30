{
  services.ghostrack-radicle-node.enable = true;
  services.radicle.settings.node = {
    alias = "personal-seed";
    relay = "never";
    seedingPolicy.default = "block";
  };
}
