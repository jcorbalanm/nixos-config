{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules/configuration.nix
    ../../modules/laptop.nix
  ];

  networking.hostName = "nixos-portatil";
}
