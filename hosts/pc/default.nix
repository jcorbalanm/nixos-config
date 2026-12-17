{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules/configuration.nix
  ];

  networking.hostName = "nixos-pc";
}
