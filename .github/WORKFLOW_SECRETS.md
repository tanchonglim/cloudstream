# Build and release workflow secrets

The APK build and pre-release workflow uses the repository's built-in `GITHUB_TOKEN` to publish the release; no GitHub App setup is required.

Configure these repository Actions secrets under **Settings → Secrets and variables → Actions**:

- `SIGNING_KEYSTORE_BASE64`: the base64-encoded contents of `keystore.jks`. Generate the value with `base64 < keystore.jks | tr -d '\n'` and save the output directly as a secret; do not commit it.
- `SIGNING_STORE_PASSWORD`: the keystore password. The current build uses this value for both the keystore and key password.

The workflow also accepts optional provider configuration secrets (`SIMKL_CLIENT_ID`, `SIMKL_CLIENT_SECRET`, `TRAKT_CLIENT_ID`, `MDL_API_KEY`, `MAL_KEY`, and `ANILIST_KEY`) and embeds them in the APK when configured.
