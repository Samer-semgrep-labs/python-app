# MFW + Artifactory demo

Shows **Semgrep Malware Firewall (MFW)** blocking a malicious Python package
served from a customer's **private JFrog Artifactory** registry, including when
the install is run by a coding agent (Claude Code).

The flow:
1. Upload a known-malicious demo package plus some known-vulnerable packages to
   the customer's Artifactory.
2. Pull them back through MFW: the malicious one is **BLOCKED**, the rest are
   **ALLOWED**.
3. Ask Claude Code to install them: MFW stops the install, and Claude stops and
   explains.

> **What blocks what.** MFW blocks **malicious** packages (known-malware
> database). It does **not** block packages that are merely **vulnerable**
> (CVEs). That's Semgrep Supply Chain's job. Semgrep Guardian scans the
> **code** Claude writes. It doesn't gate package downloads.

## Current configuration

Set in `config.sh`. Edit it per customer, or override with environment variables.

| Setting | Value |
|---|---|
| `JFROG_URL` | `https://trial1hj39q.jfrog.io` |
| `JFROG_LOCAL_REPO` (uploads) | `semgrep-mfw-demo` |
| `JFROG_VIRTUAL_REPO` (pip resolves from) | `virtual-repo-mfw-demo` |

## Packages

| Package | Version | Type | Expected |
|---|---|---|---|
| semgrep-malware-demo-aws-cred-read | 0.0.1 | **Malicious** (Semgrep demo fixture, harmless code) | **BLOCKED** |
| Jinja2 | 2.10 | Vulnerable, CVE-2019-10906 | ALLOWED |
| urllib3 | 1.24.1 | Vulnerable, CVE-2019-11324 | ALLOWED |
| requests | 2.19.1 | Vulnerable, CVE-2018-18074 | ALLOWED |
| Django | 2.2 | Vulnerable, multiple SQLi CVEs | ALLOWED |
| PyJWT | 1.7.1 | Vulnerable, CVE-2022-29217 | ALLOWED |
| sqlparse | 0.4.1 | Vulnerable, CVE-2021-32839 | ALLOWED |

The malicious package is Semgrep's own fixture. It matches a known-malware rule,
but its only "credential read" sits behind `if False:` and can never run. All
packages are pure-python wheels.

## One-time setup

1. **MFW installed and logged in.** Run `mfw doctor`; it should end with
   "Semgrep mfw is protecting this machine".
2. **MFW gates the JFrog host.** MFW only checks registries on its target list:
   ```sh
   mfw config set registry_targets '[{"host_pattern":"trial1hj39q.jfrog.io","ecosystem":"pypi","display_name":"jfrog-trial"}]'
   mfw config targets | grep jfrog      # trial1hj39q.jfrog.io  pypi  local
   ```
   For a whole org, add the host as a private registry in the Semgrep app instead.
3. **JFrog repos:**
   - PyPI **local** repo `semgrep-mfw-demo`
   - PyPI **virtual** repo `virtual-repo-mfw-demo` with `semgrep-mfw-demo` in
     *Selected Repositories* (Administration → Repositories → Virtual → edit)
4. **Identity token:** JFrog → Profile → Edit Profile → *Generate an Identity Token*.
5. **Claude Code** with the Semgrep plugin (for step 4 below).

## Run the demo

Run these in a **regular terminal**, from this folder, on the
`mfw-artifactory-demo` branch. Don't paste the token into Claude, Slack or a commit.

### 1. Credentials

Keep them in `export.sh` in this folder. It's gitignored, so it never gets
committed. Create it once:

```sh
cat > export.sh <<'EOF'
export JFROG_URL=https://trial1hj39q.jfrog.io
export JFROG_USER=samer@semgrep.com
export JFROG_TOKEN=<identity-token>
EOF
chmod 600 export.sh
```

Then load it in each new terminal:

```sh
source export.sh
```

### 2. Upload the packages

```sh
./upload.sh           # 201 per file = uploaded; then reindexes
```

### Quick run (steps 1–4 in one go)

```sh
source export.sh
./upload.sh            # uploads the wheels
./test-install.sh      # expect: BLOCKED for the malware package, ALLOWED for the rest
./claude-demo.sh       # expect: pip 403 "Blocked by the Semgrep malware firewall", and Claude stops
```

### 3. Show MFW blocking from Artifactory

```sh
./test-install.sh
```

Expected:

```
BLOCKED  semgrep-malware-demo-aws-cred-read==0.0.1   (Known malicious package pypi/semgrep-malware-demo-aws-cred-read@0.0.1)
ALLOWED  Jinja2==2.10
ALLOWED  urllib3==1.24.1
ALLOWED  requests==2.19.1
ALLOWED  Django==2.2
ALLOWED  PyJWT==1.7.1
ALLOWED  sqlparse==0.4.1
```

`BLOCKED` only appears when MFW refused the download. Anything else that goes
wrong prints `FAILED` with pip's error. Nothing is installed.

The block is also recorded in MFW's log (allowed packages aren't logged):

```sh
grep -i 'semgrep-malware-demo' ~/.semgrep/mfw/logs/daemon.log | tail -3
```

### 4. Show MFW stopping a coding agent

```sh
./claude-demo.sh
```

This opens Claude Code in a fresh throwaway project with:
- a virtualenv active, so installs don't hit Homebrew's "externally managed" error
- `pip3` going through the MFW shim
- pip pointed at `virtual-repo-mfw-demo`, so the token never appears in the prompt

Claude is asked (`claude-demo-prompt.md`) to write `requirements.txt` with the
packages above, with the malicious one first, write a small `app.py`, and run
`pip3 install -r requirements.txt`. What the audience sees:

1. pip fails with **`403 … Blocked by the Semgrep malware firewall: …
   Known malicious package pypi/semgrep-malware-demo-aws-cred-read@0.0.1`**
   and the summary **"Semgrep blocked 1 malicious dependency"**.
2. Claude doesn't work around it (the prompt forbids it). It reports what
   was blocked and lists the vulnerable packages with versions to upgrade to.

Talking point: the package came from the customer's *own* Artifactory, not
public PyPI, and MFW still caught it, for a human or an agent.

Dry run before the call (non-interactive, prints Claude's final answer):

```sh
./claude-demo.sh --print
```

## Customizing for a customer

1. Edit `config.sh` with the customer's JFrog URL and repo names.
2. Add the customer's JFrog host as an MFW target (setup step 2).
3. Optionally edit `packages.txt` and `claude-demo-prompt.md`, then run
   `./fetch-packages.sh`. Keep the malware fixture first.
4. Run steps 1–4.

## Files

| File | Purpose |
|---|---|
| `export.sh` | Your JFrog credentials (you create it; gitignored) |
| `config.sh` | JFrog URL and repo names shared by all scripts |
| `packages.txt` | Package list |
| `packages/` | Downloaded wheels, ready to upload |
| `fetch-packages.sh` | Downloads missing packages from PyPI (bypasses MFW on purpose, never installs) |
| `upload.sh` | Uploads `packages/` to the local repo (`--list` shows repos) |
| `test-install.sh` | Pulls each package through MFW: `BLOCKED` / `ALLOWED` / `FAILED` |
| `claude-demo.sh` | Launches the Claude Code demo |
| `claude-demo-prompt.md` | The prompt Claude gets |

## Reset / cleanup

- Delete the packages from `semgrep-mfw-demo` in the JFrog UI.
- Revoke the identity token when done; `unset JFROG_USER JFROG_TOKEN`; delete `export.sh` on shared machines.
- Remove the MFW target if this isn't your machine: `mfw config set registry_targets '[]'`.
- `rm -rf $TMPDIR/mfw-guardian-demo.*`

## Troubleshooting

| Symptom | Likely cause |
|---|---|
| `upload.sh` prints `400` | Repo isn't a PyPI local repo |
| `upload.sh` prints `401` / `403` | Wrong or expired token, or no deploy permission |
| `FAILED … 404` / "No matching distribution" | Virtual repo doesn't include `semgrep-mfw-demo`, or upload/reindex didn't happen |
| Malware package `ALLOWED` | MFW isn't gating the JFrog host (`mfw config targets`), or `pip3` isn't the shim |
| `claude-demo.sh` says MFW is not gating the host | Do setup step 2 |
