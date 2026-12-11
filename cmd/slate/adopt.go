package main

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"os"
	"regexp"
	"slices"
	"sort"
	"strconv"
	"strings"

	"github.com/spf13/cobra"
)

const apiBase = "https://api.cloudflare.com/client/v4"

func adoptCmd() *cobra.Command {
	return &cobra.Command{
		Use:   "adopt ZONE-ID",
		Short: "Read the records of a zone (read only) and print Nix for the data",
		Long: `Read the DNS records of the zone through the Cloudflare API and print Nix: the recordIds of the
zone, and, in comments, the records as slate.records entries to copy. It skips _acme-challenge TXT
records: Cloudflare writes them, and slate never manages them. The token is CLOUDFLARE_API_TOKEN.`,
		Args: cobra.ExactArgs(1),
		RunE: func(cmd *cobra.Command, args []string) error {
			token := os.Getenv("CLOUDFLARE_API_TOKEN")
			if token == "" {
				return errors.New("CLOUDFLARE_API_TOKEN not set; adopt needs it")
			}
			return adopt(cmd.Context(), api{base: apiBase, token: token}, args[0], cmd.OutOrStdout())
		},
	}
}

type api struct{ base, token string }

// get reads one page of a path and returns the paging info.
func (a api) get(ctx context.Context, path string, q url.Values, result any) (pages int, err error) {
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, a.base+path+"?"+q.Encode(), nil)
	if err != nil {
		return 0, err
	}
	req.Header.Set("Authorization", "Bearer "+a.token)
	res, err := http.DefaultClient.Do(req)
	if err != nil {
		return 0, err
	}
	defer res.Body.Close()
	var env struct {
		Success bool
		Errors  []struct {
			Code    int
			Message string
		}
		Result     json.RawMessage
		ResultInfo struct {
			TotalPages int `json:"total_pages"`
		} `json:"result_info"`
	}
	body, err := io.ReadAll(res.Body)
	if err != nil {
		return 0, err
	}
	// A failed call may have a body that is not JSON (a gateway page): report the status then.
	if err := json.Unmarshal(body, &env); err != nil || !env.Success {
		msg := res.Status
		if len(env.Errors) > 0 {
			msg += ": " + env.Errors[0].Message
		}
		return 0, fmt.Errorf("GET %s: %s", path, msg)
	}
	return env.ResultInfo.TotalPages, json.Unmarshal(env.Result, result)
}

type record struct {
	ID       string
	Name     string
	Type     string
	Content  string
	Proxied  bool
	TTL      int
	Priority *int
	Comment  string
	Data     map[string]any
}

func adopt(ctx context.Context, a api, zoneID string, out io.Writer) error {
	var zone struct{ Name string }
	if _, err := a.get(ctx, "/zones/"+url.PathEscape(zoneID), nil, &zone); err != nil {
		return err
	}
	var records []record
	for page, pages := 1, 1; page <= pages; page++ {
		var got []record
		q := url.Values{"page": {strconv.Itoa(page)}, "per_page": {"100"}}
		var err error
		if pages, err = a.get(ctx, "/zones/"+url.PathEscape(zoneID)+"/dns_records", q, &got); err != nil {
			return err
		}
		records = append(records, got...)
	}
	records = slices.DeleteFunc(records, func(r record) bool {
		return r.Type == "TXT" && strings.HasPrefix(r.Name, "_acme-challenge.")
	})
	sort.Slice(records, func(i, j int) bool {
		return records[i].Name+" "+records[i].Type+" "+records[i].Content <
			records[j].Name+" "+records[j].Type+" "+records[j].Content
	})

	var b strings.Builder
	fmt.Fprintf(&b, "# slate adopt: %d records of zone %s.\n", len(records), zone.Name)
	fmt.Fprintf(&b, "slate.zones.%s.recordIds = {\n", nixStr(zone.Name))
	for _, r := range records {
		fmt.Fprintf(&b, "  %s = %s;\n", nixStr(r.Name+" "+r.Type+" "+r.Content), nixStr(r.ID))
	}
	b.WriteString("};\n\n# The records as slate.records entries. Copy those that your data does not make.\n")
	seen := map[string]int{}
	for _, r := range records {
		var e strings.Builder
		writeEntry(&e, zone.Name, r, seen)
		for line := range strings.SplitSeq(strings.TrimRight(e.String(), "\n"), "\n") {
			b.WriteString("# " + line + "\n")
		}
		b.WriteString("#\n")
	}
	_, err := io.WriteString(out, b.String())
	return err
}

var keyChars = regexp.MustCompile(`[^A-Za-z0-9_-]+`)

func writeEntry(b *strings.Builder, zone string, r record, seen map[string]int) {
	rel := "@"
	switch {
	case r.Name == zone:
	case strings.HasSuffix(r.Name, "."+zone):
		rel = strings.TrimSuffix(r.Name, "."+zone)
	default:
		rel = r.Name
	}
	base := "apex"
	if rel != "@" {
		base = strings.Trim(keyChars.ReplaceAllString(rel, "-"), "-")
	}
	key := strings.ToLower(base + "-" + r.Type)
	if key[0] >= '0' && key[0] <= '9' { // OpenTofu names start with a letter or _
		key = "r-" + key
	}
	if seen[key]++; seen[key] > 1 {
		key += "-" + strconv.Itoa(seen[key])
	}
	fmt.Fprintf(b, "slate.records.%s = {\n  zone = %s;\n  name = %s;\n  type = %s;\n", key, nixStr(zone), nixStr(rel), nixStr(r.Type))
	if len(r.Data) > 0 {
		b.WriteString("  data = " + nixValue(r.Data, "  ") + ";\n")
	} else {
		fmt.Fprintf(b, "  content = %s;\n", nixStr(r.Content))
	}
	if r.Proxied {
		b.WriteString("  proxied = true;\n")
	}
	if r.TTL > 1 {
		fmt.Fprintf(b, "  ttl = %d;\n", r.TTL)
	}
	if r.Priority != nil {
		fmt.Fprintf(b, "  priority = %d;\n", *r.Priority)
	}
	if r.Comment != "" {
		fmt.Fprintf(b, "  comment = %s;\n", nixStr(r.Comment))
	}
	b.WriteString("};\n")
}

var nixEscape = strings.NewReplacer(`\`, `\\`, `"`, `\"`, "${", `\${`, "\n", `\n`, "\r", `\r`, "\t", `\t`)

func nixStr(s string) string { return `"` + nixEscape.Replace(s) + `"` }

var nixIdent = regexp.MustCompile(`^[A-Za-z_][A-Za-z0-9_'-]*$`)

// nixValue writes a decoded JSON value as Nix. indent is the indent of the line that holds it.
func nixValue(v any, indent string) string {
	switch v := v.(type) {
	case map[string]any:
		if len(v) == 0 {
			return "{ }"
		}
		keys := make([]string, 0, len(v))
		for k := range v {
			keys = append(keys, k)
		}
		sort.Strings(keys)
		var b strings.Builder
		b.WriteString("{\n")
		for _, k := range keys {
			name := k
			if !nixIdent.MatchString(k) {
				name = nixStr(k)
			}
			fmt.Fprintf(&b, "%s  %s = %s;\n", indent, name, nixValue(v[k], indent+"  "))
		}
		return b.String() + indent + "}"
	case []any:
		parts := make([]string, len(v))
		for i, e := range v {
			parts[i] = nixValue(e, indent+"  ")
		}
		return "[ " + strings.Join(parts, " ") + " ]"
	case string:
		return nixStr(v)
	case float64: // JSON numbers; the API gives whole numbers here
		return strconv.FormatFloat(v, 'f', -1, 64)
	case bool:
		return strconv.FormatBool(v)
	default:
		return "null"
	}
}
