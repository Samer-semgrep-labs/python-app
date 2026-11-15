# MFW + Artifactory demo

Shows Semgrep Malware Firewall (MFW) checking Python packages that developers
pull from a **private JFrog Artifactory PyPI registry**, not just public PyPI.

The flow: upload known-vulnerable packages to the customer's Artifactory, then
try to pull them back through the MFW-shimmed `pip3` and show which ones MFW
allows or blocks.

> **Heads-up:** the packages are real, **known-vulnerable** versions, not
> malware. MFW only blocks them if the policy blocks on vulnerabilities.
> Otherwise they show as `ALLOWED`. Check the MFW policy before the call.

## What's in this folder

| File | Purpose |
|---|---|
| `packages.txt` | Package list (`name==version`), edit per customer |
| `packages/` | The downloaded packages, ready to upload |
| `fetch-packages.sh` | Downloads anything in `packages.txt` that's missing from `packages/` |
| `upload.sh` | Lists PyPI repos, or uploads `packages/` to a local repo and reindexes |
| `test-install.sh` | Pulls each package through MFW's `pip3` and prints `ALLOWED` / `BLOCKED` |

### Default packages

| Package | Version | Known issue |
|---|---|---|
| PyYAML | 5.3.1 | CVE-2020-14343, RCE via `full_load` |
| Jinja2 | 2.10 | CVE-2019-10906, sandbox escape |
| urllib3 | 1.24.1 | CVE-2019-11324, CRLF injection |
| requests | 2.19.1 | CVE-2018-18074, credential leak on redirect |
| Django | 2.2 | Multiple SQL injection CVEs |
| Pillow | 8.0.0 | Multiple buffer overflow CVEs |

## Prerequisites

- **MFW installed** on the demo machine. Check that `command -v pip3` points at
  `~/.semgrep/mfw/shims/pip3`.
- **A JFrog instance** for the customer, for example a trial at `https://<instance>.jfrog.io`, with:
  - a PyPI **local** repo, which receives the uploads
  - a PyPI **virtual** repo in front of it, which pip resolves from (recommended)
- **An identity token:** JFrog → Profile → Edit Profile → *Generate an Identity Token*.
- `curl` and `python3`.

## Run the demo

Run these in a **regular terminal**. Don't paste the token into Claude, Slack or
a commit.

### 1. Get on the demo branch

```sh
cd ~/semgrep/demos/github/python-app
git switch mfw-artifactory-demo
cd mfw-artifactory-demo
```

### 2. Set credentials (environment only)

```sh
export JFROG_URL=https://<instance>.jfrog.io
export JFROG_USER=<email>
export JFROG_TOKEN=<identity-token>
```

### 3. (Optional) Refresh the packages

Only needed if you changed `packages.txt` or `packages/` is empty. It needs no
credentials and downloads straight from PyPI, bypassing the MFW shims on
purpose.

```sh
./fetch-packages.sh
```

### 4. Find the repo names

```sh
./upload.sh
```

This prints the PyPI repos on the instance as JSON. Note the **local** repo key
and the **virtual** repo key.

### 5. Upload the packages

```sh
./upload.sh <local-repo>
```

Each file prints an HTTP status, where `201` means uploaded. The script then
reindexes the repo. It exits non-zero if any upload failed.

### 6. Pull the packages through MFW

```sh
./test-install.sh <virtual-repo>
```

Example output:

```
pip3 resolves to: /Users/<you>/.semgrep/mfw/shims/pip3   (should be the MFW shim)
BLOCKED  PyYAML==5.3.1
ALLOWED  Jinja2==2.10
...
```

This uses `pip3 download --no-deps`, so nothing is installed. If a line says
`BLOCKED`, the cause could also be an auth or index error. Run the package by
hand (below) to see MFW's actual message.

### 7. Live single-package moment (good for screen share)

```sh
pip3 download --no-deps --no-cache-dir -d /tmp/mfw-demo \
  --index-url "https://${JFROG_USER/@/%40}:${JFROG_TOKEN}@${JFROG_URL#https://}/artifactory/api/pypi/<virtual-repo>/simple" \
  PyYAML==5.3.1
```

This shows MFW's block message for a package served from the customer's own
Artifactory.

## Customizing for a customer

1. Edit `packages.txt`, for example to add packages from the customer's stack.
2. Run `./fetch-packages.sh`.
3. Run steps 4–6 against the customer's instance.

## Reset / cleanup

- Delete the uploaded packages from the local repo in the JFrog UI, or delete
  the repo.
- Revoke the identity token when the demo is done.
- `unset JFROG_URL JFROG_USER JFROG_TOKEN`
- `rm -rf /tmp/mfw-demo`

## Troubleshooting

| Symptom | Likely cause |
|---|---|
| `upload.sh` prints `401` | Wrong user or token, or the token expired |
| `upload.sh` prints `403` | User lacks deploy permission on the repo |
| `upload.sh` prints `405` | Repo key is a remote or virtual repo; upload to the **local** one |
| Everything `ALLOWED` | MFW policy doesn't block on vulnerabilities, or `pip3` isn't the MFW shim |
| Everything `BLOCKED` | Usually an auth or index URL error; run step 7 to see the real error |
