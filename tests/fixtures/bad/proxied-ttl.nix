# expect: records.a: a proxied record needs ttl = 1 (automatic), not 300
{
  slate.zones."example.com".id = "00000000000000000000000000000001";
  slate.records.a = {
    zone = "example.com";
    name = "a";
    type = "A";
    content = "192.0.2.1";
    proxied = true;
    ttl = 300;
  };
}
