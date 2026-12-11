# A managed zone (imported, prevent_destroy) and a resource of the raw layer.
{
  slate.zones."example.com" = {
    id = "00000000000000000000000000000001";
    manage = true;
    account = "00000000000000000000000000000009";
  };

  slate.resources.cloudflare_zone_setting.https = {
    zone_id = "00000000000000000000000000000001";
    setting_id = "always_use_https";
    value = "on";
  };
}
