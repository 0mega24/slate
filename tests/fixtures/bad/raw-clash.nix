# expect: slate.resources.cloudflare_dns_record.a is also made by the typed options
{
  slate.zones."example.com".id = "00000000000000000000000000000001";
  slate.records.a = {
    zone = "example.com";
    name = "a";
    type = "A";
    content = "192.0.2.1";
  };
  slate.resources.cloudflare_dns_record.a = {
    zone_id = "x";
  };
}
