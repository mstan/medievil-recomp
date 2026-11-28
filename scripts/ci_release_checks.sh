#!/usr/bin/env bash
set -euo pipefail
set -euo pipefail
ZIP=$(ls dist/*-"${PSX_ARTIFACT}".zip | head -1)
if command -v python3 >/dev/null 2>&1; then
  python3 psxrecomp/tools/ci/audit_setup_package_platform_copy.py "${ZIP}"
else
  python psxrecomp/tools/ci/audit_setup_package_platform_copy.py "${ZIP}"
fi

if [[ "${RUNNER_OS}" == "Linux" ]]; then
set -euo pipefail
mapfile -t ZIPS < <(find dist -maxdepth 1 -type f -name '*-linux-x64.zip' -print)
if [[ "${#ZIPS[@]}" -ne 1 ]]; then
  echo "::error::expected one Linux archive, found ${#ZIPS[@]}"
  exit 1
fi
ZIP="${ZIPS[0]}"
STAGE="${RUNNER_TEMP}/glibc-floor"
rm -rf "${STAGE}"
mkdir -p "${STAGE}"
unzip -q "${ZIP}" -d "${STAGE}"
mapfile -t SETUP_HOSTS < <(find "${STAGE}" -maxdepth 1 -type f -perm -u+x -print)
if [[ "${#SETUP_HOSTS[@]}" -ne 1 ]]; then
  echo "::error::expected one executable setup host, found ${#SETUP_HOSTS[@]}"
  exit 1
fi
MAX_ALLOWED=2.31
for binary in \
    "${SETUP_HOSTS[0]}" \
    "${STAGE}/psxrecomp/recompiler/build/psxrecomp-game" \
    "${STAGE}/psxrecomp/recompiler/build/psxrecomp-bios"; do
  test -f "${binary}"
  relative="${binary#${STAGE}/}"
  max_required="$(objdump -T "${binary}" \
    | sed -n 's/.*GLIBC_\([0-9][0-9.]*\).*/\1/p' \
    | sort -V | tail -1)"
  test -n "${max_required}"
  echo "${relative}: max GLIBC_${max_required}"
  if [[ "$(printf '%s\n%s\n' "${MAX_ALLOWED}" "${max_required}" | sort -V | tail -1)" != "${MAX_ALLOWED}" ]]; then
    echo "::error::${relative} requires GLIBC_${max_required}; maximum is GLIBC_${MAX_ALLOWED}"
    exit 1
  fi
done

fi
