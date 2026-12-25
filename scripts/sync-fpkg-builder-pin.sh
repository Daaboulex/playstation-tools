if [ ! -f fpkg-builder.json ]; then
  echo "run this from the playstation-tools root: fpkg-builder.json is not in $(pwd)" >&2
  exit 1
fi

release=$(curl -fsSL --retry 5 --retry-all-errors "https://api.github.com/repos/thanhsondev/PSVIETHOA-FPKG-Builder/releases/latest")
tag=$(jq -er '.tag_name' <<<"$release")
version=${tag#v}

hash_for() {
  local asset digest hex
  asset="PSVIETHOA-FPKG-Builder-${version}-Linux-$1.tar.gz"
  digest=$(jq -er --arg asset "$asset" '[.assets[] | select(.name == $asset)] | if length == 1 then .[0].digest else error("expected one asset named \($asset), found \(length)") end' <<<"$release")
  case "$digest" in
  sha256:*) ;;
  *)
    echo "release $tag publishes no sha256 digest for $asset: got '$digest'" >&2
    exit 1
    ;;
  esac
  hex=${digest#sha256:}
  if [ ${#hex} -ne 64 ]; then
    echo "release $tag gives a sha256 digest of ${#hex} hex digits for $asset, not 64" >&2
    exit 1
  fi
  printf 'sha256-%s' "$(printf '%s' "$hex" | tr 'a-f' 'A-F' | basenc --base16 -d | base64 -w0)"
}

x64=$(hash_for x64)
arm64=$(hash_for arm64)
pin=$(jq -n --arg version "$version" --arg x64 "$x64" --arg arm64 "$arm64" '{version: $version, hashes: {"x86_64-linux": $x64, "aarch64-linux": $arm64}}')

if [ "$(jq -S . fpkg-builder.json)" = "$(jq -S . <<<"$pin")" ]; then
  echo "fpkg-builder.json already pins PSVIETHOA FPKG Builder $version"
  exit 0
fi

printf '%s\n' "$pin" >fpkg-builder.json.new
mv fpkg-builder.json.new fpkg-builder.json
echo "fpkg-builder.json now pins PSVIETHOA FPKG Builder $version, from GitHub's digests of the x64 and arm64 archives"
