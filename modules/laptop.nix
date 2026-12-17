# Laptop-only additions. Imported from hosts/portatil only.
{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    macchanger
  ];

  home-manager.users.jcorbalan.programs.zsh.shellAliases = {
    change-mac = "sudo bash -c 'sudo tailscale down; systemctl stop NetworkManager; macchanger -r wlp4s0; sudo systemctl start NetworkManager'";
    restore-mac = "sudo bash -c 'sudo tailscale down; systemctl stop NetworkManager; macchanger -p wlp4s0; sudo systemctl start NetworkManager'";
    disable-battery-conservation = "sudo /home/jcorbalan/lenovo-legion5-15arh05-scripts/BatteryConservation/disable_battery_conservation.sh";
    enable-battery-conservation = "sudo /home/jcorbalan/lenovo-legion5-15arh05-scripts/BatteryConservation/enable_battery_conservation.sh";
  };

  # Extra Vitals sensor; merged with the shared list in dconf.nix.
  home-manager.users.jcorbalan.dconf.settings."org/gnome/shell/extensions/vitals".hot-sensors = [
    "_battery_time_left_"
  ];
}
