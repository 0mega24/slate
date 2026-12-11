# expect: records.b: same name, type and content as records.a
{
  slate.zones."example.com".id = "00000000000000000000000000000001";
  slate.records.a = {
    zone = "example.com";
    name = "a";
    type = "A";
    content = "192.0.2.1";
  };
  slate.records.b = {
    zone = "example.com";
    name = "a.example.com";
    type = "A";
    content = "192.0.2.1";
  };
}
