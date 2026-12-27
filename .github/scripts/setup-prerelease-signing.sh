#!/usr/bin/env bash
set -euo pipefail

readonly REPOSITORY="tanchonglim/cloudstream"
readonly KEYSTORE_DIR="${HOME}/.cloudstream-signing"
readonly KEYSTORE_PATH="${KEYSTORE_DIR}/keystore.jks"

for command in gh keytool base64; do
  if ! command -v "$command" >/dev/null 2>&1; then
    echo "Required command not found: $command" >&2
    exit 1
  fi
done

gh auth status --hostname github.com >/dev/null
gh repo view "$REPOSITORY" --json nameWithOwner >/dev/null

printf '%s\n' \
  'This creates a NEW Android signing key and replaces the workflow signing secrets.' \
  'Apps signed with a different key cannot be upgraded with this key.' \
  'Type CREATE-NEW-KEY to continue:'
read -r confirmation
if [[ "$confirmation" != "CREATE-NEW-KEY" ]]; then
  echo "Cancelled; no key or secrets were changed."
  exit 1
fi

existing_secrets="$(gh secret list --repo "$REPOSITORY" --json name --jq '.[].name')"
if grep -Eq '^(SIGNING_KEYSTORE_BASE64|SIGNING_STORE_PASSWORD)$' <<<"$existing_secrets"; then
  echo "At least one signing secret already exists. Refusing to overwrite it." >&2
  echo "Review the existing secrets in GitHub before proceeding." >&2
  exit 1
fi

read -rsp 'Choose a signing password (at least 12 characters): ' SIGNING_STORE_PASSWORD
printf '\n'
read -rsp 'Confirm signing password: ' password_confirmation
printf '\n'
if [[ "$SIGNING_STORE_PASSWORD" != "$password_confirmation" ]]; then
  echo "Passwords do not match." >&2
  exit 1
fi
if (( ${#SIGNING_STORE_PASSWORD} < 12 )); then
  echo "Use a password at least 12 characters long." >&2
  exit 1
fi
export SIGNING_STORE_PASSWORD
unset password_confirmation
trap 'unset SIGNING_STORE_PASSWORD' EXIT

if [[ -e "$KEYSTORE_PATH" ]]; then
  echo "Keystore already exists at $KEYSTORE_PATH; refusing to overwrite it." >&2
  exit 1
fi

umask 077
mkdir -p "$KEYSTORE_DIR"
chmod 700 "$KEYSTORE_DIR"
keytool -genkeypair -v \
  -keystore "$KEYSTORE_PATH" \
  -storetype JKS \
  -alias key0 \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000 \
  -dname "CN=CloudStream Release, O=CloudStream, C=US" \
  -noprompt \
  -storepass:env SIGNING_STORE_PASSWORD \
  -keypass:env SIGNING_STORE_PASSWORD
chmod 600 "$KEYSTORE_PATH"

base64 < "$KEYSTORE_PATH" | tr -d '\n' \
  | gh secret set SIGNING_KEYSTORE_BASE64 --repo "$REPOSITORY"
printf '%s' "$SIGNING_STORE_PASSWORD" \
  | gh secret set SIGNING_STORE_PASSWORD --repo "$REPOSITORY"

printf 'Configured signing secrets. Keep a secure backup of %s; do not commit or share it.\n' "$KEYSTORE_PATH"
