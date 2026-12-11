# The common record types, proxied, MX priority, SRV data, a comment, prevent_destroy.
{
  slate.zones."example.com".id = "00000000000000000000000000000001";

  slate.records = {
    apex = {
      zone = "example.com";
      name = "@";
      type = "A";
      content = "192.0.2.10";
      proxied = true;
    };
    www = {
      zone = "example.com";
      name = "www";
      type = "CNAME";
      content = "example.com";
      proxied = true;
      comment = "site";
    };
    v6 = {
      zone = "example.com";
      name = "v6.example.com"; # the full name is also fine
      type = "AAAA";
      content = "2001:db8::10";
      ttl = 300;
      preventDestroy = true;
    };
    mx = {
      zone = "example.com";
      name = "@";
      type = "MX";
      content = "mail.example.com";
      priority = 10;
    };
    spf = {
      zone = "example.com";
      name = "@";
      type = "TXT";
      content = "v=spf1 -all";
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
    caa = {
      zone = "example.com";
      name = "@";
      type = "CAA";
      data = {
        flags = 0;
        tag = "issue";
        value = "letsencrypt.org";
      };
    };
  };
}
