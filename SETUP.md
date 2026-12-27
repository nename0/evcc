# Configure deployment automation

## Repository

1. Under [General](https://github.com/nename0/evcc/settings), set the default branch to `my-deployment-schedule` and enable Issues.
2. In [Pages](https://github.com/nename0/evcc/settings/pages), set Build and deployment → Source to **GitHub Actions**. Skip the suggested templates.
3. In [Environments](https://github.com/nename0/evcc/settings/environments), create `evcc-deployment` and `evcc-apt`. For each, under Deployment branches and tags select **Selected branches and tags**, add a **Branch** rule for exactly `my-deployment-schedule` and leave reviewers empty for unattended runs. The Pages deployment uses the protected `evcc-apt` environment. GitHub's automatically created `github-pages` environment is unused. Keep the credentials below in their respective environments.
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

## Actions allowlist

Under [Settings → Actions → General](https://github.com/nename0/evcc/settings/actions), choose **Allow nename0, and select non-nename0, actions and reusable workflows**. Keep the existing entries under **Allow specified actions and reusable workflows** and append the following comma-separated list. Save the settings. This includes the upload action used internally by the Pages action.

```text
actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1,
actions/setup-go@d8cbb8045d7f43706b9177cceb36c1f91a6644d5,
actions/create-github-app-token@acaece7d8da19e4b5d04e168913c70a76932682e,
actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9,
actions/upload-artifact@043fb46d1a93c77aae656e7c1c64a875d1fc6a0a,
actions/download-artifact@9000827ccba6bdab643e8b6fd33ac0654aef8333,
actions/upload-pages-artifact@184611a949513b20f61dfa428290541c8711cfdf,
actions/deploy-pages@368f82528645a54fb793d4d04e342629a3f51346,
voidzero-dev/setup-vp@cab1ab9eaff52d4857875f4f2c016e36af8f2c76
```

## First release

Open [Actions → Update deployments](https://github.com/nename0/evcc/actions/workflows/my-update.yml) → **Run workflow**. Choose `my-deployment-schedule`, select `both`, leave the push SHA empty and run. The optional dry run compiles without changing branches, tags or issues. The next scheduled run also works. After the update creates a tag, follow the separate Release evcc run.
