# The data a consumer writes: zones and the DNS records in them.
{ lib, ... }:
let
  inherit (lib) mkOption types;

  # The record types the provider accepts.
  recordTypes = [
    "A"
    "AAAA"
    "CAA"
    "CERT"
    "CNAME"
    "DNSKEY"
    "DS"
    "HTTPS"
    "LOC"
    "MX"
    "NAPTR"
    "NS"
    "OPENPGPKEY"
    "PTR"
    "SMIMEA"
    "SRV"
    "SSHFP"
    "SVCB"
    "TLSA"
    "TXT"
    "URI"
  ];
in
{
  options.slate = {
    zones = mkOption {
      type = types.attrsOf (
        types.submodule {
          options = {
            id = mkOption {
              type = types.str;
              example = "00000000000000000000000000000001";
              description = "The zone ID. Records name their zone by it, and imports need it.";
            };
            manage = mkOption {
              type = types.bool;
              default = false;
              description = ''
                Also make a cloudflare_zone resource, imported from `id`, with prevent_destroy.
                Needs `account` and a token with Zone edit.
              '';
            };
            account = mkOption {
              type = types.nullOr types.str;
              default = null;
              description = "The account ID that owns the zone. Needed for `manage`.";
            };
            recordIds = mkOption {
              type = types.attrsOf types.str;
              default = { };
              example = {
                "www.example.com A 192.0.2.10" = "00000000000000000000000000000002";
              };
              description = ''
                Record IDs of the records that exist now, as "<fqdn> <type> <content>" -> ID.
                `slate adopt` writes it. A record whose key is here is imported by an import block.
              '';
            };
          };
        }
      );
      default = { };
      description = "The zones, by name.";
    };

    records = mkOption {
      type = types.attrsOf (
        types.submodule {
          options = {
            zone = mkOption {
              type = types.str;
              example = "example.com";
              description = "The name of a zone in `slate.zones`.";
            };
            name = mkOption {
              type = types.str;
              example = "www";
              description = ''"@", a name relative to the zone, or the full name. It is written as the full name.'';
            };
            type = mkOption {
              type = types.enum recordTypes;
              description = "The record type.";
            };
            content = mkOption {
              type = types.nullOr types.str;
              default = null;
              description = "The record value. Null for the types that use `data`.";
            };
            data = mkOption {
              type = types.nullOr (types.attrsOf types.anything);
              default = null;
              description = "Structured value, passed as is (SRV, CAA, HTTPS, ...).";
            };
            proxied = mkOption {
              type = types.bool;
              default = false;
              description = "Send the traffic through Cloudflare. Only A, AAAA and CNAME.";
            };
            ttl = mkOption {
              type = types.ints.positive;
              default = 1;
              description = "Seconds. 1 is automatic, which proxied records need.";
            };
            priority = mkOption {
              type = types.nullOr types.ints.u16;
              default = null;
              description = "MX and URI.";
            };
            comment = mkOption {
              type = types.nullOr types.str;
              default = null;
              description = "A note on the record.";
            };
            preventDestroy = mkOption {
              type = types.bool;
              default = false;
              description = "Make OpenTofu refuse to destroy the record.";
            };
          };
        }
      );
      default = { };
      description = "The DNS records, by key. The key is the OpenTofu resource name: letters, digits, _ and -, not starting with a digit or -.";
    };
  };
}
