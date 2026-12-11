# Reusable GNOME extension release workflow

[`.github/workflows/gnome-extension-release.yml`](../.github/workflows/gnome-extension-release.yml)
builds, releases and uploads my GNOME Shell extensions. It runs three jobs:

- `build`: runs the optional checks, builds `<extension-uuid>.shell-extension.zip`
  with `dbus-run-session -- <build-script> zip`, verifies it and uploads it as an artifact.
- `release`: on `v*` tag pushes only, creates the GitHub release with that ZIP
  (the only job with `contents: write`).
- `ego`: uploads the ZIP to extensions.gnome.org after a release, or on a manual
  run with `do-ego-upload`; it has no GitHub token permissions.

| Input | Type | Default | Purpose |
| --- | --- | --- | --- |
| `build-script` | string | required | Build script, e.g. `./smartautomoveng.sh` |
| `extension-uuid` | string | required | Extension UUID and ZIP prefix |
| `do-ego-upload` | boolean | `false` | Upload to EGO on runs that create no release |
| `run-version-check` | boolean | `false` | Run `<build-script> check-version` |
| `check-tag-version` | boolean | `false` | Require tag `v<version-name>` from `<extension-uuid>/metadata.json` |

Secrets: `EGO_USERNAME` and `EGO_PASSWORD` (both required, passed explicitly).

Callers pin the full commit SHA of a release tag and grant `contents: write` to the job:

```yaml
jobs:
    release:
        permissions:
            contents: write
        uses: ChrisLauinger77/ChrisLauinger77/.github/workflows/gnome-extension-release.yml@<full-sha> # v1.0.0
        with:
            build-script: "./smartautomoveng.sh"
            extension-uuid: "SmartAutoMoveNG@lauinger-clan.de"
            do-ego-upload: ${{ inputs.do_ego_upload == true }}
            run-version-check: true
            check-tag-version: true
        secrets:
            EGO_USERNAME: ${{ secrets.EGO_USERNAME }}
            EGO_PASSWORD: ${{ secrets.EGO_PASSWORD }}
```

## Versioning

Callers only receive a change after a new `vMAJOR.MINOR.PATCH` tag exists;
Renovate then proposes the new SHA in each extension repository without a
release age delay.

[`.github/workflows/tag-gnome-extension-release.yml`](../.github/workflows/tag-gnome-extension-release.yml)
creates that tag on every push to `main` that changes
`gnome-extension-release.yml`. It reads the Conventional Commit messages of
all commits since the last `vMAJOR.MINOR.PATCH` tag that changed the reusable
workflow, so squash-merge PRs with a conventional title:

| Commits since the last tag | Tag |
| --- | --- |
| any `type!: ...` or `BREAKING CHANGE:` footer | none: push the new major tag by hand |
| otherwise any `feat: ...` / `feat(scope): ...` | next minor, e.g. `v1.0.1` → `v1.1.0` |
| otherwise, e.g. only Renovate's `chore(deps): ...` | next patch, e.g. `v1.0.1` → `v1.0.2` |

Because the whole range counts, a bump stays correct when GitHub replaces a
pending run or one push carries several commits, and automatic tagging stays
paused after a breaking change until the major tag exists.

A commit that already carries a `v*` tag is skipped. Removing or renaming an
input or secret, or adding a required one, is a breaking change. For a major
release, tag the merge commit yourself:

```sh
git pull --ff-only
git tag v2.0.0
git push origin refs/tags/v2.0.0
```
