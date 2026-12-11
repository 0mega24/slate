package main

import (
	"context"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

const zoneJSON = `{"success":true,"result":{"id":"zone1","name":"example.com"}}`

const page1 = `{"success":true,"result_info":{"page":1,"total_pages":2},"result":[
 {"id":"id-a","name":"example.com","type":"A","content":"192.0.2.10","proxied":true,"ttl":1},
 {"id":"id-acme","name":"_acme-challenge.example.com","type":"TXT","content":"token","ttl":60}]}`

const page2 = `{"success":true,"result_info":{"page":2,"total_pages":2},"result":[
 {"id":"id-mx","name":"example.com","type":"MX","content":"mail.example.com","priority":10,"ttl":3600,"comment":"mail"},
 {"id":"id-srv","name":"_sip._tls.example.com","type":"SRV","content":"1 5061 sip.example.com","ttl":1,
  "data":{"priority":1,"weight":2,"port":5061,"target":"sip.example.com"}},
 {"id":"id-a2","name":"www.example.com","type":"A","content":"192.0.2.10","ttl":1},
 {"id":"id-a3","name":"www.example.com","type":"A","content":"192.0.2.11","ttl":1}]}`

func server(t *testing.T) api {
	t.Helper()
	mux := http.NewServeMux()
	mux.HandleFunc("/zones/zone1", func(w http.ResponseWriter, r *http.Request) { w.Write([]byte(zoneJSON)) })
	mux.HandleFunc("/zones/zone1/dns_records", func(w http.ResponseWriter, r *http.Request) {
		if r.Method != http.MethodGet || r.Header.Get("Authorization") != "Bearer tok" {
			http.Error(w, `{"success":false,"errors":[{"message":"bad request"}]}`, http.StatusForbidden)
			return
		}
		if r.URL.Query().Get("page") == "2" {
			w.Write([]byte(page2))
			return
		}
		w.Write([]byte(page1))
	})
	s := httptest.NewServer(mux)
	t.Cleanup(s.Close)
	return api{base: s.URL, token: "tok"}
}

func TestAdopt(t *testing.T) {
	var out strings.Builder
	if err := adopt(context.Background(), server(t), "zone1", &out); err != nil {
		t.Fatal(err)
	}
	got := out.String()
	for _, want := range []string{
		`slate.zones."example.com".recordIds = {`,
		`"example.com A 192.0.2.10" = "id-a";`, // both pages are read
		`"example.com MX mail.example.com" = "id-mx";`,
		`"www.example.com A 192.0.2.11" = "id-a3";`,
		"# slate.records.apex-a = {",
		"#   proxied = true;",
		"#   priority = 10;",
		"#   ttl = 3600;",
		`#   comment = "mail";`,
		"# slate.records.www-a-2 = {", // a second record of one name and type gets its own key
		"# slate.records._sip-_tls-srv = {",
		`#     target = "sip.example.com";`,
		`#     weight = 2;`,
	} {
		if !strings.Contains(got, want) {
			t.Errorf("output lacks %q:\n%s", want, got)
		}
	}
	if strings.Contains(got, "acme") {
		t.Errorf("output has the _acme-challenge record:\n%s", got)
	}
	if strings.Contains(got, "content = \"1 5061") {
		t.Errorf("a record with data also has content:\n%s", got)
	}
}

func TestAdoptRefused(t *testing.T) {
	a := server(t)
	a.token = "wrong"
	err := adopt(context.Background(), a, "zone1", &strings.Builder{})
	if err == nil || !strings.Contains(err.Error(), "bad request") {
		t.Errorf("adopt with a wrong token = %v, want the API's message", err)
	}
}
