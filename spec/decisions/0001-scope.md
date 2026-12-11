# 0001: scope of slate

Status: accepted, 2026-12-11

## Decision

- Slate makes `cloudflare_dns_record` and, with `manage = true`, `cloudflare_zone`. Other
  resources use bedrock's raw layer.
- Slate has a flake input: bedrock (the core), with nixpkgs taken from it. Provider:
  `cloudflare/cloudflare` from nixpkgs, version in `lib/default.nix`; the flake fails to evaluate
  when nixpkgs has another version.
- Records that are not in the data are left alone. Slate has no "delete what is not listed".
- `_acme-challenge` TXT records are not managed. The edge writes them; `slate adopt` skips them.
- Existing objects come in by `import` blocks from `recordIds`, so the first plan shows no change.
- Checks cover only what the API refuses. A rule that only limits is not a check.
- The token comes from `CLOUDFLARE_API_TOKEN`; state is kept outside this repo.

## Why

DNS data that is not in the data must stay safe: mail and verification records are often made by
hand or by other tools. Adoption by import gives a zero-change first plan, so the first apply
cannot change a live record by surprise.
