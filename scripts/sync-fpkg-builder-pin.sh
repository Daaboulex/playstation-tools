if [ ! -f fpkg-builder.json ]; then
  echo "run this from the playstation-tools root: fpkg-builder.json is not in $(pwd)" >&2
  exit 1
fi

release=$(curl -fsSL --retry 5 --retry-all-errors "https://api.github.com/repos/thanhsondev/PSVIETHOA-FPKG-Builder/releases/latest")
tag=$(jq -er '.tag_name' <<<"$release")
version=${tag#v}
asset="PSVIETHOA-FPKG-Builder-${version}-Linux-x64.tar.gz"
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
sri="sha256-$(printf '%s' "$hex" | tr 'a-f' 'A-F' | basenc --base16 -d | base64 -w0)"

if jq -e --arg version "$version" --arg hash "$sri" '.version == $version and .hash == $hash' fpkg-builder.json >/dev/null; then
  echo "fpkg-builder.json already pins PSVIETHOA FPKG Builder $version"
  exit 0
fi

jq -n --arg version "$version" --arg hash "$sri" '{version: $version, hash: $hash}' >fpkg-builder.json.new
mv fpkg-builder.json.new fpkg-builder.json
echo "fpkg-builder.json now pins PSVIETHOA FPKG Builder $version, from GitHub's digest of $asset"
