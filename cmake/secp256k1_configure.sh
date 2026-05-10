#!/usr/bin/env bash
# Out-of-tree configure for libsecp256k1-zkp (ExternalProject helper).
# If the source tree was previously configured in-tree, automake leaves
# config.status there and VPATH builds refuse to run until distclean.
set -euo pipefail
binary_dir=$1
source_dir=$2
install_dir=$3
shift 3
if [[ -f "${source_dir}/config.status" ]]; then
  make -C "${source_dir}" distclean
fi
mkdir -p "${binary_dir}"
cd "${binary_dir}"
exec "${source_dir}/configure" "$@" --prefix="${install_dir}"
