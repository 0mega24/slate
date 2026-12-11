# slate's lib: Cloudflare zones and DNS records as bedrock data.
{ lib, mkTool }:
let
  # Also the version in nixpkgs (flake.nix checks that they match).
  providerVersion = "5.27.0";

  # The full name of a record: "@" is the zone, a name already in the zone stays, else it is
  # relative to the zone.
  fqdn =
    zone: name:
    if name == "@" then
      zone
    else if name == zone || lib.hasSuffix ".${zone}" name then
      name
    else
      "${name}.${zone}";
in
mkTool {
  name = "slate";
  schema = ./schema.nix;
  checks = import ./checks.nix { inherit lib fqdn; };
  render = import ./render.nix { inherit lib fqdn providerVersion; };
}
// {
  inherit providerVersion;
}
