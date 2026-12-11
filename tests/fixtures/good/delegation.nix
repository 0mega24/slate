# NS records in the parent zone delegate a child zone; the API allows them, so no check refuses them.
{
  slate.zones."example.com".id = "00000000000000000000000000000001";
  slate.zones."sub.example.com".id = "00000000000000000000000000000002";
  slate.records.sub-ns = {
    zone = "example.com";
    name = "sub.example.com";
    type = "NS";
    content = "ns1.example.net";
  };
}
