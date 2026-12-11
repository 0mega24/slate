# slate

Cloudflare zones and DNS records from Nix data, through an OpenTofu plan. It is built on
[bedrock](https://github.com/0mega24/bedrock): `slate plan`, `slate apply` (the saved plan only)
and `slate state` come from there. The provider is `cloudflare/cloudflare` 5.27 from nixpkgs.

Zones and DNS records are typed and checked. Every other Cloudflare resource goes through the raw
layer: `slate.resources.<type>.<name> = { ... }` (also `slate.data` and `slate.imports`).

## Data

```nix
slate.zones."example.com" = {
  id = "<zone id>";   # required
  manage = false;     # true: also a cloudflare_zone resource, imported from id, prevent_destroy
  account = null;     # needed for manage
  recordIds = { };    # "<fqdn> <type> <content>" -> record ID, written by `slate adopt`
};
slate.records.www = { # the key is the OpenTofu resource name
  zone = "example.com";
  name = "www";       # "@", relative to the zone, or the full name
  type = "A";
  content = "192.0.2.10"; # or `data = { ... }` for SRV, CAA, HTTPS, ...
  proxied = false;
  ttl = 1;            # 1 is automatic
  priority = null;    # MX, URI
  comment = null;
  preventDestroy = false;
};
```

A record whose `"<fqdn> <type> <content>"` is in the `recordIds` of its zone gets an `import`
block, so the first plan shows no change for it. A record with `data` has no content to build the
key from: it matches the one key with its name and type. Keep the import blocks after the import;
OpenTofu ignores an import of an object that is in the state already.

## Checks

Slate refuses only what the API refuses. Each error names the record.

- a full name in another declared zone and not in its own (NS delegation to a child zone is
  allowed); a zone that is not in `slate.zones`
- two records with the same name, type and content
- a CNAME next to any other record at the same name (also another CNAME)
- `proxied` on a type other than A, AAAA, CNAME; `proxied` with a TTL other than 1
- `content` and `data` both set, or both unset
- `manage = true` without `account`

## Adopt

```sh
CLOUDFLARE_API_TOKEN=... slate adopt <zone id>
```

Reads the records of the zone (read only, all pages) and prints Nix: the `recordIds` of the zone
and, in comments, every record as a `slate.records` entry to copy (mail, verification TXT). It
skips `_acme-challenge` TXT records. Values are printed as the API gives them; a TXT value may come
with quotes, and the data must say the same for the import to plan no change.

## Token

`CLOUDFLARE_API_TOKEN` only, from the environment. The token decides the reach: slate manages
what the token can edit.

| Need | Permission |
|---|---|
| Records, `slate adopt` | Zone: DNS: Edit (Read for adopt alone), for each zone |
| `manage = true` | Zone: Zone: Edit |

## Layout

- `lib/`: `schema.nix` (options), `checks.nix`, `render.nix`, `default.nix` (mkTool)
- `cmd/slate/`: the binary (bedrock's `tool.Main` and the `adopt` command)
- `tests/`: fixtures (`good`, `bad` with an `# expect:` line), golden JSON, `run.sh`
- `spec/decisions/`: decision records
