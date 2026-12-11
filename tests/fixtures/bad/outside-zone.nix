# expect: records.a: name a.example.org is in zone example.org, not in zone example.com
{
  slate.zones."example.com".id = "00000000000000000000000000000001";
  slate.zones."example.org".id = "00000000000000000000000000000002";
  slate.records.a = {
    zone = "example.com";
    name = "a.example.org";
    type = "A";
    content = "192.0.2.1";
  };
}
