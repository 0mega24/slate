# expect: records.s: set content or data, not both
{
  slate.zones."example.com".id = "00000000000000000000000000000001";
  slate.records.s = {
    zone = "example.com";
    name = "s";
    type = "SRV";
    content = "x";
    data = {
      port = 1;
    };
  };
}
