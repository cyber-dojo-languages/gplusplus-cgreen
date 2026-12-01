#!/bin/bash -Eeu

# Appends one test framework to the test_frameworks list the base image
# wrote in /versions.json, keeping any entry an earlier image added. Stops
# the build if the list is not found, rather than record nothing.
add_test_framework()
{
  local -r name="${1}"
  local -r version="${2}"
  local -r entry="{\"name\": \"${name}\", \"version\": \"${version}\"}"
  if grep --quiet '"test_frameworks": \[\]' /versions.json; then
    sed -i "s|\"test_frameworks\": \[\]|\"test_frameworks\": [${entry}]|" /versions.json
  else
    sed -i "/\"test_frameworks\": \[/s|}\]|}, ${entry}]|" /versions.json
  fi
  if ! grep --quiet --fixed-strings "${entry}" /versions.json; then
    echo "Could not add ${name} to /versions.json" >&2
    cat /versions.json >&2
    exit 1
  fi
}

apt-get update
apt-get install --yes cmake git

# Install the newest cgreen release, resolved here at build time so a rebuild
# picks up the next release by itself. The newest is the highest X.Y.Z tag,
# not GitHub's releases/latest, which names whichever release was published
# last, so a patch to an older line would win. git reads the tags without
# the API, which rate limits by IP.
readonly CGREEN_TAG=$(git ls-remote --tags --refs https://github.com/cgreen-devs/cgreen.git \
  | sed --quiet 's|.*refs/tags/\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\)$|\1|p' \
  | sort --version-sort \
  | tail -n 1)

# An empty tag means the tags could not be read or have changed shape,
# not that cgreen stopped releasing, so stop rather than install nothing.
if [ -z "${CGREEN_TAG}" ]; then
  echo 'Found no cgreen X.Y.Z tag at github.com/cgreen-devs/cgreen' >&2
  exit 1
fi

git clone --branch "${CGREEN_TAG}" https://github.com/cgreen-devs/cgreen.git
cd cgreen
cmake .
make
make install
cd ..
rm -rf cgreen
apt-get remove --yes cmake git

add_test_framework Cgreen "${CGREEN_TAG#v}"
cat /versions.json
