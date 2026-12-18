#!/usr/bin/env bash
# Download and verify the Codex-built V8 for a target.
#
# Usage: scripts/fetch-v8.sh --source <dir> --target <triple> [--cache <dir>]
#
# Codex links V8 with the `ptrcomp_sandbox_release` profile, which crates.io does
# not have. Upstream's package builder compiles it with Bazel; the same build is
# published as release assets of openai/codex (rusty-v8-v<version>), used here.
# The V8 version comes from the source's Cargo.lock, the per-target checksum
# manifest is checked against third_party/v8/rusty_v8_<version>_release_manifests.sha256
# in the source, and both artifacts are checked against that manifest.
#
# Prints RUSTY_V8_ARCHIVE=... and RUSTY_V8_SRC_BINDING_PATH=... for $GITHUB_ENV
# or for `export`.

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require python3

source_dir=""
target=""
cache=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --source) source_dir="${2:?}"; shift 2 ;;
    --target) target="${2:?}"; shift 2 ;;
    --cache) cache="${2:?}"; shift 2 ;;
    *) die "unknown argument: $1" ;;
  esac
done
[[ -n "$source_dir" && -n "$target" ]] || die "usage: $0 --source <dir> --target <triple> [--cache <dir>]"
source_dir="$(cd "$source_dir" && pwd)"
[[ -f "${source_dir}/codex-rs/Cargo.lock" ]] || die "not a Codex source tree: $source_dir"

python3 -I - "$source_dir" "$target" "$cache" <<'PY'
import hashlib
import shutil
import sys
import tempfile
import time
import tomllib
from pathlib import Path
from urllib.request import urlopen

source, target = Path(sys.argv[1]), sys.argv[2]
cache = Path(sys.argv[3] or Path(tempfile.gettempdir()) / "codex-package")
profile = "ptrcomp_sandbox_release"


def checksums(path):
    """The {file name: SHA-256} of a checksum list."""
    lines = path.read_text(encoding="utf-8").splitlines()
    return {name.strip(): digest for digest, name in (line.split(maxsplit=1) for line in lines)}


def fetch(name, expected):
    """The cached file, downloaded when it is missing or does not match."""
    if expected is None:
        sys.exit(f"error: no trusted SHA-256 for {name} (V8 {version})")
    path = directory / name
    if path.is_file() and sha256(path) == expected:
        return path
    partial = path.with_name(f"{name}.tmp")
    # A fresh query avoids cached GitHub redirects with expired signatures.
    with urlopen(f"{release}/{name}?cache_bust={time.time_ns()}", timeout=120) as response:
        with partial.open("wb") as output:
            shutil.copyfileobj(response, output)
    if sha256(partial) != expected:
        partial.unlink()
        sys.exit(f"error: {name} does not match its SHA-256 {expected}")
    return partial.replace(path)


def sha256(path):
    with path.open("rb") as file:
        return hashlib.file_digest(file, "sha256").hexdigest()


lock = tomllib.loads((source / "codex-rs/Cargo.lock").read_text(encoding="utf-8"))
versions = {package["version"] for package in lock["package"] if package["name"] == "v8"}
if len(versions) != 1:
    sys.exit(f"error: expected one v8 version in Cargo.lock, found {sorted(versions)}")
version = versions.pop()
print(f"V8 {version} for {target}", file=sys.stderr)

release = f"https://github.com/openai/codex/releases/download/rusty-v8-v{version}"
directory = cache / f"rusty-v8-{version}-{target}"
directory.mkdir(parents=True, exist_ok=True)

pins = source / f"third_party/v8/rusty_v8_{version.replace('.', '_')}_release_manifests.sha256"
if not pins.is_file():
    sys.exit(f"error: {pins} is missing: upstream pins no published build of V8 {version}")
manifest_name = f"rusty_v8_{profile}_{target}.sha256"
manifest = checksums(fetch(manifest_name, checksums(pins).get(manifest_name)))

windows = "-windows-" in target
archive = f"rusty_v8_{profile}_{target}.lib.gz" if windows else f"librusty_v8_{profile}_{target}.a.gz"
binding = f"src_binding_{profile}_{target}.rs"
print(f"RUSTY_V8_ARCHIVE={fetch(archive, manifest.get(archive))}")
print(f"RUSTY_V8_SRC_BINDING_PATH={fetch(binding, manifest.get(binding))}")
PY
