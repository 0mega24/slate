# expect: zones.example.com: manage = true needs account
{
  slate.zones."example.com" = {
    id = "00000000000000000000000000000001";
    manage = true;
  };
}
