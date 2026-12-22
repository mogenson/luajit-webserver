{
  description = "Async HTTP webserver for LuaJIT built on lua-async and luajit-libuv";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    lua-async.url = "github:mogenson/lua-async";
    luajit-libuv.url = "github:mogenson/luajit-libuv";
    luajit-libcurl.url = "github:mogenson/luajit-libcurl";
  };

  outputs =
    {
      self,
      nixpkgs,
      lua-async,
      luajit-libuv,
      luajit-libcurl,
    }:
    let
      systems = [
        "aarch64-darwin"
        "x86_64-linux"
      ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
    in
    {
      packages = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = pkgs.luajit.pkgs.buildLuaPackage {
            pname = "luajit-webserver";
            version = "0.1.0";
            src = self;
            dontBuild = true;
            propagatedBuildInputs = [
              pkgs.luajit.pkgs.penlight
              lua-async.packages.${system}.default
              luajit-libuv.packages.${system}.default
            ];
            installPhase = ''
              runHook preInstall
              mkdir -p $out/share/lua/${pkgs.luajit.luaversion}/webserver
              install -Dm644 webserver/*.lua $out/share/lua/${pkgs.luajit.luaversion}/webserver/
              runHook postInstall
            '';
          };
        }
      );

      devShells = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};

          pl-definitions = pkgs.fetchFromGitHub {
            owner = "goldenstein64";
            repo = "pl-definitions";
            rev = "bb653648e5f15eb5a69587ecacb8e7b671e0d258";
            sha256 = "0nwsy2a4vfh3159klr645f0dn7pvbh4xs5dzy8v2ac9zhl3s2vlh";
          };

          lua = pkgs.luajit.withPackages (p: [
            p.busted
            p.penlight
            lua-async.packages.${system}.default
            luajit-libuv.packages.${system}.default
            luajit-libcurl.packages.${system}.default
          ]);
          libPath = pkgs.lib.makeLibraryPath [
            pkgs.curl
            pkgs.libuv
          ];
        in
        {
          default = pkgs.mkShell {
            packages = [
              pkgs.curl
              pkgs.libuv
              lua
              pkgs.lua-language-server
            ];

            shellHook = ''
              export DYLD_LIBRARY_PATH="${libPath}''${DYLD_LIBRARY_PATH:+:$DYLD_LIBRARY_PATH}"
              export LD_LIBRARY_PATH="$DYLD_LIBRARY_PATH"

              mkdir -p .direnv/lua-libs
              ln -sfn ${pl-definitions}/library/pl .direnv/lua-libs/pl
              ln -sfn ${lua-async.packages.${system}.default}/share/lua/${pkgs.luajit.luaversion}/async.lua .direnv/lua-libs/async.lua
              ln -sfn ${luajit-libuv.packages.${system}.default}/share/lua/${pkgs.luajit.luaversion}/libuv.lua .direnv/lua-libs/libuv.lua
              ln -sfn ${luajit-libcurl.packages.${system}.default}/share/lua/${pkgs.luajit.luaversion}/libcurl.lua .direnv/lua-libs/libcurl.lua
            '';
          };
        }
      );
    };
}
