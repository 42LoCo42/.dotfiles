{ lib, ... }: {
  options.rice.metrics = lib.mkOption {
    type = lib.types.anything;
    default = null;
  };
}
