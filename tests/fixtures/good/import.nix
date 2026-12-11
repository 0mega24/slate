# Records that exist now are taken by import blocks; a record with data matches by name and type.
{
  slate.zones."example.com" = {
    id = "00000000000000000000000000000001";
    recordIds = {
      "www.example.com A 192.0.2.10" = "00000000000000000000000000000002";
      "_sip._tls.example.com SRV 1 2 5061 sip.example.com" = "00000000000000000000000000000003";
    };
  };

  slate.records = {
    www = {
      zone = "example.com";
      name = "www";
      type = "A";
      content = "192.0.2.10";
    };
    new = {
      zone = "example.com";
      name = "new";
      type = "A";
      content = "192.0.2.11";
    };
    sip = {
      zone = "example.com";
      name = "_sip._tls";
      type = "SRV";
      data = {
        priority = 1;
        weight = 2;
        port = 5061;
        target = "sip.example.com";
      };
    };
  };
}
