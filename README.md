# evcc deployments

This fork builds [evcc](https://github.com/evcc-io/evcc) with local adaptations for two sites.

| Site | Source | Linux binary | Debian architecture |
| --- | --- | --- | --- |
| WD | [my-deployment-wd](https://github.com/nename0/evcc/tree/my-deployment-wd) | ARMv6 | armhf |
| OE | [my-deployment-oe](https://github.com/nename0/evcc/tree/my-deployment-oe) | ARM64 | arm64 |

The default branch `my-deployment-schedule` holds the deployment workflows and their configuration. It has an independent history. Make application changes on the deployment branches.
