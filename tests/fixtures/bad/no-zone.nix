# expect: records.a: zone nope.org is not in slate.zones
{
  slate.records.a = {
    zone = "nope.org";
    name = "a";
    type = "A";
    content = "192.0.2.1";
  };
}
