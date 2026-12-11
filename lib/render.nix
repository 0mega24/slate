# The data as OpenTofu JSON: cloudflare_dns_record, cloudflare_zone and the import blocks.
{
  lib,
  fqdn,
  providerVersion,
}:
cfg:
let
  resourceName = lib.replaceStrings [ "." ] [ "_" ];

  # The record ID that the zone's recordIds holds for the record, or null. A record with `data` has
  # no content to build the key from, so it matches the one key of its name and type.
  recordId =
    r:
    let
      z = cfg.zones.${r.zone};
      prefix = "${lib.toLower (fqdn r.zone r.name)} ${r.type} ";
      keys = lib.filter (lib.hasPrefix prefix) (lib.attrNames z.recordIds);
    in
    if r.content != null then
      z.recordIds.${prefix + r.content} or null
    else if lib.length keys == 1 then
      z.recordIds.${lib.head keys}
    else
      null;

  dnsRecord =
    r:
    {
      zone_id = cfg.zones.${r.zone}.id;
      name = fqdn r.zone r.name;
      inherit (r) type ttl proxied;
    }
    // lib.optionalAttrs (r.content != null) { inherit (r) content; }
    // lib.optionalAttrs (r.data != null) { inherit (r) data; }
    // lib.optionalAttrs (r.priority != null) { inherit (r) priority; }
    // lib.optionalAttrs (r.comment != null) { inherit (r) comment; }
    // lib.optionalAttrs r.preventDestroy { lifecycle.prevent_destroy = true; };

  managed = lib.filterAttrs (_: z: z.manage) cfg.zones;
in
{
  terraform.required_providers.cloudflare = {
    source = "cloudflare/cloudflare";
    version = providerVersion;
  };
  # The token comes from CLOUDFLARE_API_TOKEN.
  provider.cloudflare = { };

  resource = {
    cloudflare_dns_record = lib.mapAttrs (_: dnsRecord) cfg.records;
    cloudflare_zone = lib.mapAttrs' (
      name: z:
      lib.nameValuePair (resourceName name) {
        inherit name;
        account.id = z.account;
        lifecycle.prevent_destroy = true;
      }
    ) managed;
  };

  # The blocks stay after the import: OpenTofu ignores the import of an object in the state.
  import =
    lib.concatLists (
      lib.mapAttrsToList (
        key: r:
        let
          id = recordId r;
        in
        lib.optional (id != null) {
          to = "cloudflare_dns_record.${key}";
          id = "${cfg.zones.${r.zone}.id}/${id}";
        }
      ) cfg.records
    )
    ++ lib.mapAttrsToList (name: z: {
      to = "cloudflare_zone.${resourceName name}";
      inherit (z) id;
    }) managed;
}
