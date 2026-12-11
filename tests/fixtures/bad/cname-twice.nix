# expect: records.c1: CNAME at a.example.com shares its name with records.c2
{
  slate.zones."example.com".id = "00000000000000000000000000000001";
  slate.records.c1 = {
    zone = "example.com";
    name = "a";
    type = "CNAME";
    content = "b.example.com";
  };
  slate.records.c2 = {
    zone = "example.com";
    name = "a";
    type = "CNAME";
    content = "c.example.com";
  };
}
