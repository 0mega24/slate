// Command slate plans and applies Cloudflare zones and DNS records made by slate.lib, through
// bedrock's core. Its own command is adopt, which reads a zone and prints Nix.
package main

import (
	"github.com/spf13/cobra"

	"github.com/0mega24/bedrock/tool"
)

func main() {
	tool.Main(tool.Tool{
		Name:  "slate",
		Env:   []string{"CLOUDFLARE_API_TOKEN"},
		Extra: []*cobra.Command{adoptCmd()},
	})
}
