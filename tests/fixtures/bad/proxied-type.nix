# expect: records.m: proxied is only for A, AAAA and CNAME, not MX
{
  slate.zones."example.com".id = "00000000000000000000000000000001";
  slate.records.m = {
    zone = "example.com";
    name = "@";
    type = "MX";
    content = "mail.example.com";
    proxied = true;
  };
}
