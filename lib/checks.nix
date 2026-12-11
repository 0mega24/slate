# What the Cloudflare API refuses and option types cannot say. Each error names the record.
{ lib, fqdn }:
cfg:
let
  recs = lib.mapAttrsToList (
    key: r:
    r
    // {
      inherit key;
      fq = lib.toLower (fqdn r.zone r.name);
    }
  ) cfg.records;

  inZone = z: n: n == z || lib.hasSuffix ".${z}" n;

  # Records with one fqdn+type+content are one record to the API. Data records compare by data.
  identity =
    r: "${r.fq} ${r.type} ${if r.content != null then r.content else builtins.toJSON r.data}";

  perRecord =
    r:
    let
      n = lib.toLower r.name;
      # A full name in another declared zone and not in the record's own: the record was meant for
      # that zone. A name in its own zone is allowed, also one that a child zone holds (NS
      # delegation).
      elsewhere = lib.filter (z: z != r.zone && inZone z n && !inZone r.zone n) (lib.attrNames cfg.zones);
    in
    lib.optional (!(cfg.zones ? ${r.zone})) "records.${r.key}: zone ${r.zone} is not in slate.zones"
    ++ map (z: "records.${r.key}: name ${r.name} is in zone ${z}, not in zone ${r.zone}") elsewhere
    ++ lib.optional (
      r.proxied
      && !lib.elem r.type [
        "A"
        "AAAA"
        "CNAME"
      ]
    ) "records.${r.key}: proxied is only for A, AAAA and CNAME, not ${r.type}"
    ++ lib.optional (
      r.proxied && r.ttl != 1
    ) "records.${r.key}: a proxied record needs ttl = 1 (automatic), not ${toString r.ttl}"
    ++ lib.optional (
      r.content != null && r.data != null
    ) "records.${r.key}: set content or data, not both"
    ++ lib.optional (r.content == null && r.data == null) "records.${r.key}: set content or data";

  # A CNAME cannot share its name with any other record, also not with another CNAME.
  cnames = lib.concatLists (
    lib.mapAttrsToList (
      fq: group:
      lib.optionals (lib.length group > 1) (
        lib.concatMap (
          r:
          lib.optional (r.type == "CNAME")
            "records.${r.key}: CNAME at ${fq} shares its name with ${
              lib.concatMapStringsSep ", " (o: "records.${o.key}") (lib.filter (o: o.key != r.key) group)
            }"
        ) group
      )
    ) (lib.groupBy (r: r.fq) recs)
  );

  duplicates = lib.concatLists (
    lib.mapAttrsToList (
      id: group:
      map (
        r: "records.${r.key}: same name, type and content as records.${(lib.head group).key} (${id})"
      ) (lib.tail group)
    ) (lib.groupBy identity recs)
  );

  zones = lib.mapAttrsToList (
    name: z: lib.optional (z.manage && z.account == null) "zones.${name}: manage = true needs account"
  ) cfg.zones;
in
lib.concatMap perRecord recs ++ cnames ++ duplicates ++ lib.concatLists zones
