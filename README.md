# slate

Cloudflare from Nix data, through an OpenTofu plan. Zones and DNS records are typed and checked;
every other Cloudflare resource (rules, Tunnel, Access, Workers) works through the raw layer.
slate applies only a plan you have seen, and adopts existing records so the first plan shows no
change. Provider: `cloudflare/cloudflare` 5.27 from nixpkgs.

Built on [bedrock](https://github.com/0mega24/bedrock), like
[quarry](https://github.com/0mega24/quarry) (Proxmox VE) and
[outcrop](https://github.com/0mega24/outcrop) (DigitalOcean).

## Install

```nix
{
  inputs.slate.url = "github:0mega24/slate";

  outputs = { nixpkgs, slate, ... }: let
    system = "x86_64-linux";
    pkgs = nixpkgs.legacyPackages.${system};
  in {
    # The configuration slate plans: `slate plan .#cloudflare`.
    packages.${system}.cloudflare = slate.lib.config {
      inherit pkgs;
      modules = [ ./cloudflare.nix ];
    };
  };
}
```

The CLI is `packages.<system>.slate`.

## Example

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

## Commands

| Command | What it does |
|---|---|
| `slate plan .#cloudflare` | Builds the configuration, plans, and saves the plan (exit 2: changes) |
| `slate apply` | Applies the saved plan only; refuses when the configuration changed |
| `slate adopt ZONE-ID` | Prints the `recordIds` of a zone and its records as Nix (read only) |
| `slate state save FILE` / `restore FILE` | The state, encrypted with sops (sops from your PATH) |
| `slate state list\|show\|rm\|mv` | OpenTofu state commands in the work folder |

The work folder is `${XDG_STATE_HOME:-$HOME/.local/state}/slate`, or `$SLATE_DIR`.

### Adopt

```sh
CLOUDFLARE_API_TOKEN=... slate adopt <zone id>
```

Reads the records of the zone (read only, all pages) and prints Nix: the `recordIds` of the zone
and, in comments, every record as a `slate.records` entry to copy (mail, verification TXT). It
skips `_acme-challenge` TXT records. Values are printed as the API gives them; a TXT value may come
with quotes, and the data must say the same for the import to plan no change.

## Raw layer

```nix
slate.resources.cloudflare_ruleset.redirects = { zone_id = "<zone id>"; kind = "zone"; phase = "http_request_dynamic_redirect"; name = "redirects"; rules = [ ]; };
slate.imports = [ { to = "cloudflare_ruleset.redirects"; id = "zones/<zone id>/<ruleset id>"; } ];
```

A raw object with the same type and name as a typed one is an error.

## Checks

Slate refuses only what the API refuses. Each error names the record.

- a full name in another declared zone and not in its own (NS delegation to a child zone is
  allowed); a zone that is not in `slate.zones`
- two records with the same name, type and content
- a CNAME next to any other record at the same name (also another CNAME)
- `proxied` on a type other than A, AAAA, CNAME; `proxied` with a TTL other than 1
- `content` and `data` both set, or both unset
- `manage = true` without `account`

## Token

`CLOUDFLARE_API_TOKEN` only, from the environment. The token decides the reach: slate manages
what the token can edit.

| Need | Permission |
|---|---|
| Records, `slate adopt` | Zone: DNS: Edit (Read for adopt alone), for each zone |
| `manage = true` | Zone: Zone: Edit |

## Develop

| Command | What it does |
|---|---|
| `make check` | The merge gate: format, lint, tests, build |
| `make test` | Go tests, fixtures, golden files, `tofu validate`; no Cloudflare account |
| `make fmt` / `make check format` | Format / check the format |

## License

Apache-2.0. Copyright 2026 Sean Lidy (0mega24/omega24). See [LICENSE](LICENSE).
