# evcc deployments

This fork builds [evcc](https://github.com/evcc-io/evcc) with local adaptations for two sites.

| Site | Source | Linux binary | Debian architecture |
| --- | --- | --- | --- |
| WD | [my-deployment-wd](https://github.com/nename0/evcc/tree/my-deployment-wd) | ARMv6 | armhf |
| OE | [my-deployment-oe](https://github.com/nename0/evcc/tree/my-deployment-oe) | ARMv7 (Raspberry Pi 2 Model B Rev 1.1) | armhf |

The default branch `my-deployment-schedule` holds the deployment workflows and their configuration. It has an independent history. Make application changes on the deployment branches.

## Releases

Read [SETUP.md](SETUP.md) for the GitHub App, GPG, Pages, Actions policy and first release.

- At 15:00 UTC every Friday and Sunday, [Update deployments](https://github.com/nename0/evcc/actions/workflows/my-update.yml) checks the highest numeric upstream `major.minor.patch` tag. Each site is independent. A local rebase replays its linear commits from the previous release, including changes you have pushed. Keep experiments on separate branches.
- A manual branch push, including a force push, requests a revision on the branch's current upstream base. Superseded commits are skipped. The workflow compiles the proposed commit for its target before atomically pushing a new tag and updating the branch with a lease. An automated branch update does not allocate another revision.
- The first tag for an upstream version is `my-wd-0.321.1-1` or `my-oe-0.321.1-1`, for example. The revision increments numerically. Leave published tags in place when rewriting branches. The full tag is embedded in the binary. The Debian version for these examples is `0.321.1-1`.
- After pushing the branch and tag, the update workflow dispatches [Release evcc](https://github.com/nename0/evcc/actions/workflows/my-release.yml) on this branch. If you push a tag yourself, run Release evcc manually with that tag. Compilation runs without signing credentials. GitHub [Releases](https://github.com/nename0/evcc/releases) hold standalone executables. The signed APT repositories retain up to three versions per site. The shared publisher restores both directories, updates one and deploys a single Pages artifact. The `gh-pages` branch is created on first successful publication.

## Install on a site

First verify the architecture with `dpkg --print-architecture`. Choose **one** site, disable other evcc APT sources, and back up your existing executable, configuration and database. Check `systemctl cat evcc.service` for the actual executable path and any Linux capabilities you rely on.

Run the following on the device. Both sites use `armhf`. Choose `site=oe` for the Raspberry Pi 2 Model B Rev 1.1. Compare the displayed fingerprint with the one recorded during key creation, using a trusted copy.

```sh
site=wd
key=$(mktemp)
curl -fsSL https://nename0.github.io/evcc/evcc-archive-keyring.gpg -o "$key"
gpg --show-keys --fingerprint "$key"
```

After verifying the fingerprint, continue in the same shell.

```sh
sudo install -d -m 0755 /etc/apt/keyrings
sudo install -m 0644 "$key" /etc/apt/keyrings/evcc.gpg
rm "$key"
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/evcc.gpg] https://nename0.github.io/evcc/$site stable main" | sudo tee /etc/apt/sources.list.d/evcc-local.list
sudo apt update
apt-cache policy evcc
sudo apt install evcc
```

The only installed file is `/usr/bin/evcc`. Keep your service and its existing arguments. If necessary, point the old binary path at `/usr/bin/evcc` with a symlink or change the service's executable path. Run `sudo systemctl daemon-reload` if you edited the unit, then restart it once and check `systemctl status evcc.service`. Future upgrades run `systemctl try-restart evcc.service` so a stopped service stays stopped.

For subsequent updates use `sudo apt update && sudo apt upgrade`. To inspect older versions use `apt-cache policy evcc`. Check database compatibility and backups before downgrading.

## Recovery

- **Conflict.** The automation reports the files and commit in one issue per site. Resolve the rebase locally from a fresh deployment checkout. Replay just your commits using `git rebase --onto <new-release> <previous-release>`, then push with `git push --force-with-lease`. A successful automated tag push closes the issue.
- **Failed compilation.** The workflow leaves remote refs unchanged. Fix the source and push again. For an update from upstream, rerun Update deployments.
- **Tag exists but publication failed.** Run Release evcc on `my-deployment-schedule` with the exact existing tag. The scheduled job also retries the latest missing release. Rebuilding an existing version never replaces an already published package or binary.
- **Concurrent edit.** Refresh the branch before retrying. Do not force a stale local copy over a newer automated update.

## Local checks

Run `tests/deployment.sh` with Bash and Git. It uses disposable remotes and checks version selection, divergent maintenance releases, rebase conflicts and stale leases. Run `tests/apt.sh` as a regular user with nFPM, gettext, GnuPG, apt-utils and dpkg installed. It signs fixture packages with a disposable key and checks both sites with isolated APT state.
