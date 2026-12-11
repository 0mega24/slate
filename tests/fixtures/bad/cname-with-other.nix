# expect: records.c: CNAME at a.example.com shares its name with records.a
{
  slate.zones."example.com".id = "00000000000000000000000000000001";
  slate.records.a = {
    zone = "example.com";
    name = "a";
    type = "A";
    content = "192.0.2.1";
  };
  slate.records.c = {
    zone = "example.com";
    name = "a";
    type = "CNAME";
    content = "b.example.com";
  };
}
