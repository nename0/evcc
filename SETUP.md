# Configure deployment automation

## Repository

1. Under [General](https://github.com/nename0/evcc/settings), set the default branch to `my-deployment-schedule` and enable Issues.
2. In [Pages](https://github.com/nename0/evcc/settings/pages), set Build and deployment → Source to **GitHub Actions**. Skip the suggested templates.
3. In [Environments](https://github.com/nename0/evcc/settings/environments), create `evcc-deployment` and `evcc-apt`. For each, under Deployment branches and tags select **Selected branches and tags**, add a **Branch** rule for exactly `my-deployment-schedule` and leave reviewers empty for unattended runs. Apply the same branch rule to `github-pages`. Keep the credentials below in their respective environments.
4. Allow force pushes to the two deployment branches for the owner and automation. Keep `my-deployment-schedule` protected from rewrites. The publisher replaces the generated `gh-pages` snapshot with a lease. Do not edit that branch manually.

## GitHub App

1. Open [New GitHub App](https://github.com/settings/apps/new) in the account that owns the fork. Use a unique name such as `nename0-evcc-deploy` and homepage `https://github.com/nename0/evcc`. Leave callback and setup URLs empty. Uncheck **Active** under Webhook.
2. Give the app **Contents** and **Workflows** repository permissions, both **Read and write**. Leave the other defaults. Upstream updates can change workflow files. Choose **Only on this account** and create the app.
3. On the app's General page, copy the **Client ID** (starts with `Iv`). Under Private keys choose **Generate a private key**. Store the downloaded PEM securely.
4. Select **Install App** → **Install** next to your account → **Only select repositories** → `nename0/evcc` → **Install**.
5. Under [Environments](https://github.com/nename0/evcc/settings/environments) → `evcc-deployment`, add the environment variable `APP_CLIENT_ID` and the environment secret `APP_PRIVATE_KEY`. Paste the entire PEM including the BEGIN and END lines, with real line breaks. No OAuth client secret is needed.

## APT signing key

Use a dedicated passphrase-protected key on a trusted local machine. Save the passphrase in a password manager. These commands create an isolated GnuPG directory and export the private key to a file readable only by your user.

```sh
umask 077
keydir=$(mktemp -d "$HOME/evcc-apt.XXXXXXXX")
gpg --homedir "$keydir" --quick-generate-key 'nename0 evcc APT' rsa3072 sign 3y
gpg --homedir "$keydir" --fingerprint
gpg --homedir "$keydir" --armor --export-secret-keys > "$keydir/apt-private.asc"
printf 'Signing key directory: %s\n' "$keydir"
```

Record the full fingerprint for client installation. Back up the key and revocation certificate securely offline. Plan renewal before expiry. Never commit the exported file or paste it into chat.

Under [Environments](https://github.com/nename0/evcc/settings/environments) → `evcc-apt`, add two **environment secrets**.

| Name | Value |
| --- | --- |
| `APT_SIGNING_KEY` | Entire contents of `apt-private.asc`, including the armor lines |
| `APT_PASSPHRASE` | The passphrase used when generating the key |

Remove the temporary exported file after storing and backing up the key. The publisher derives the public key automatically. Existing repositories reject unexpected key changes.
