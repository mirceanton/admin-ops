#!/usr/bin/env bash
set -euo pipefail

image=${1:?pass the image reference to publish}
patch_dir=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

git clone --quiet --depth 1 --branch 0.7.2 https://github.com/home-operations/konflate.git "$work/konflate"
git clone --quiet --depth 1 --branch v0.8.2 https://github.com/home-operations/flate.git "$work/konflate/flate"
test "$(git -C "$work/konflate" rev-parse HEAD)" = 0e09d34f0b66900d1d0939bac79329aecf59f63a
test "$(git -C "$work/konflate/flate" rev-parse HEAD)" = 618e44b5785f81a16f64217f0323f0934d638580
git -C "$work/konflate/flate" apply "$patch_dir/private-agent-source.patch"
git -C "$work/konflate" apply "$patch_dir/complete-render-check.patch"

# Keep upstream's UI and distroless build and test both local patches in the Go builder.
python3 - "$work/konflate/Dockerfile" <<'PY'
import pathlib
import sys

path = pathlib.Path(sys.argv[1])
dockerfile = path.read_text()
anchor = "COPY cmd/ cmd/"
assert dockerfile.count(anchor) == 1
dockerfile = dockerfile.replace(anchor, """COPY flate/ flate/
RUN cd flate && go test ./internal/engine/source/git -run '^TestHomeOpsAgentsAuth$'
RUN go mod edit -replace=github.com/home-operations/flate=./flate
COPY cmd/ cmd/""")
anchor = "COPY --from=ui /ui/dist/ internal/web/dist/"
assert dockerfile.count(anchor) == 1
path.write_text(dockerfile.replace(anchor, anchor + "\nRUN go test ./internal/server -run '^TestCompleteAdvisoryDiff$'"))
PY

docker buildx build --platform linux/amd64 --push \
  --build-arg NODE_VERSION=26.15.0 --build-arg PNPM_VERSION=12.27.0 \
  --build-arg GO_VERSION=1.27.4 --build-arg VERSION=0.7.2 \
  --label org.opencontainers.image.source=https://github.com/mirceanton/admin-ops \
  --tag "$image" "$work/konflate"
