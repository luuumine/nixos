{ lib, ... }:

let
  fleet = import ../../hosts/fleet.nix { inherit lib; };
  loginServer = fleet.luminet.services.headscale.domain;
  vpnDomain = "vpn.luuumine.com";
in
{
  imports = [
    ./ssh.nix
    ./caddy.nix
    ./firewall.nix
    ./headscale.nix
    ./tailscale.nix
    ./mullvad.nix
    ./routing
  ];

  _module.args = {
    inherit loginServer;
    inherit vpnDomain;
  };
}
