{
  description = "slate: Cloudflare zones and DNS records from Nix data, through an OpenTofu plan";

  inputs = {
    bedrock.url = "github:0mega24/bedrock";
    nixpkgs.follows = "bedrock/nixpkgs";
  };

  outputs =
    {
      self,
      bedrock,
      nixpkgs,
    }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      lib = import ./lib {
        inherit (nixpkgs) lib;
        inherit (bedrock.lib) mkTool;
      };
      provider = pkgs.terraform-providers.cloudflare_cloudflare;
    in
    # The data names this provider version; the plugin that OpenTofu runs must be the same.
    assert provider.version == lib.providerVersion;
    {
      inherit lib;

      packages.${system} = {
        slate = bedrock.lib.mkPackage {
          inherit pkgs;
          name = "slate";
          version = "0.1.0";
          plugins = p: [ p.cloudflare_cloudflare ];
          env = [ "CLOUDFLARE_API_TOKEN" ];
          cli = {
            src = nixpkgs.lib.fileset.toSource {
              root = ./.;
              fileset = nixpkgs.lib.fileset.unions [
                ./go.mod
                ./go.sum
                ./cmd
              ];
            };
            vendorHash = "sha256-R40J8FoTznVYMbasWXhe6Rmz+LwqlgOu+pLRikbs7Zo=";
            subPackages = [ "cmd/slate" ];
          };
        };
        default = self.packages.${system}.slate;
      };

      devShells.${system}.default = pkgs.mkShellNoCC {
        packages = [
          (pkgs.opentofu.withPlugins (p: [ p.cloudflare_cloudflare ]))
          bedrock.packages.${system}.fixtures
          pkgs.nixfmt
          pkgs.statix
          pkgs.deadnix
          pkgs.jq
          pkgs.go
        ];
        # No C compiler here: with cgo on, Go links test binaries against a glibc the shell does
        # not bring, which a machine may not have.
        env.CGO_ENABLED = "0";
      };

      formatter.${system} = pkgs.nixfmt;
    };
}
