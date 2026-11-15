# MFW + Artifactory demo

Shows Semgrep Malware Firewall (MFW) checking Python packages pulled from a
private JFrog Artifactory PyPI registry instead of public PyPI.

The packages are real, **known-vulnerable** versions (see `packages.txt`), not
malware. MFW only blocks them if the policy is set to block on vulnerabilities;
otherwise the demo shows them being allowed.

## Per-customer setup

1. In the customer's JFrog instance, create a PyPI **local** repo (uploads go
   here) and, ideally, a **virtual** repo in front of it (pip resolves from it).
2. Generate an identity token: Profile → Edit Profile → Generate an Identity Token.
3. Export credentials in your own terminal (don't paste the token into chat or commit it):

   ```sh
   export JFROG_URL=https://<instance>.jfrog.io
   export JFROG_USER=<email>
   export JFROG_TOKEN=<token>
   ```

## Run

```sh
./fetch-packages.sh              # only needed if packages/ is empty or packages.txt changed
./upload.sh                      # lists the PyPI repos on the instance
./upload.sh <local-repo>         # uploads packages/ (201 = success) and reindexes
./test-install.sh <virtual-repo> # pulls each package through the MFW pip3 shim
```

`test-install.sh` prints `ALLOWED` / `BLOCKED` per package and installs nothing.

## Reset between customers

Delete the uploaded packages from the customer's local repo, or delete the
trial repo. Revoke the identity token when the demo is done.
