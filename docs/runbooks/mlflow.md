# Runbook: MLflow on debian-02

The tracking URL is `https://mlops.home.sauers.link`. Dockhand builds the
`GitOps-Docker/mlflow` stack on debian-02 through Hawser. Clients authenticate to
MLflow, which stores metadata in Postgres on debian-01 and proxies artifact reads
and writes to the `mlflow` bucket on SeaweedFS.

## Initial deployment

1. **Provision the S3 identity and bucket.** From the IaC repo, add both keys to
   `ansible/inventory/group_vars/all/secrets.yml` using the names in
   `secrets.yml.example`. Generate `seaweedfs_mlflow_access_key` with
   `openssl rand -hex 16` and `seaweedfs_mlflow_secret_key` with
   `openssl rand -hex 32`. The playbook fails at credential templating until
   both values exist. Keep this same pair for the Dockhand stack.

   ```bash
   just play truenas_s3_and_borgbackup --limit lxc-1 --tags seaweedfs
   ```

   On `lxc-1`, confirm that the listing contains a row named `mlflow`.
   A second playbook run should skip bucket creation.

   ```bash
   printf '%s\n' s3.bucket.list | /usr/local/bin/weed shell -master=127.0.0.1:9333 -filer=127.0.0.1:7888
   ```

2. **Check the DNS alias.** From the IaC repo, run `just plan`. The
   `cloudflare_dns_record.mlops_dot_home` resource defines an unproxied CNAME
   from `mlops.home` to `mlflow.debian-02.prod.home.sauers.link`. If the plan
   shows no change to that record, continue to the next step. If it needs
   creating or updating, review the full plan, resolve unrelated changes
   separately, then review and approve the plan shown by `just apply`.
   [DNS definition](../../tofu/cloudflare_dns.tofu)

3. **Create the databases.** In `psql`, connect as a Postgres administrator to
   the `postgres` database on debian-01. Generate a URL-safe password with
   `openssl rand -hex 32` and enter it at the `\password` prompts. Use the same
   password as `DB_PASS` below. Run the statements with autocommit enabled.

   ```postgresql
   CREATE ROLE mlflow LOGIN;
   \password mlflow
   CREATE DATABASE mlflow OWNER mlflow;
   CREATE DATABASE mlflow_auth OWNER mlflow;
   ```

4. **Configure Authentik.** Create the groups `mlflow` and `mlflow-admin`. Add
   tracking users to the first group and MLflow administrators to the second.
   Give each account an email address. In **Applications → Applications**, create
   an application with slug `mlflow` and a linked **OAuth2/OpenID Provider**.

   - Choose a **Confidential** client, select the authorization flow and a
     signing key, and save the client ID and secret for Dockhand.
   - Register **Strict** redirect URI `https://mlops.home.sauers.link/callback`.
   - Select the default `openid`, `profile` and `email` scope mappings and enable
     **Include claims in id_token**. The default `profile` mapping emits the
     `groups` claim as group names. The plugin checks this claim for `mlflow`
     (user) or `mlflow-admin` (administrator). If you restrict application access
     through group bindings, allow either group.

   The discovery endpoint for this slug is
   `https://auth.home.sauers.link/application/o/mlflow/.well-known/openid-configuration`.
   [Authentik OAuth2 provider](https://docs.goauthentik.io/add-secure-apps/providers/oauth2/)
   · [Default scope mappings](https://github.com/goauthentik/authentik/blob/version/2026.8.3/blueprints/system/providers-oauth2.yaml)

5. **Deploy the Git stack.** Make the reviewed `mlflow/` directory available on
   the GitOps-Docker branch Dockhand tracks. Create a Git stack named `mlflow`
   in the **debian-02** environment, select `mlflow/compose.yaml`, and enable
   **Build images on deploy**. The first build needs internet access from
   debian-02 to Docker Hub for the Python base and PyPI for package wheels.

   Check the actual subnet on debian-02. The plugin trusts forwarded headers
   from peers in the configured range. The exact frontend CIDR remains valid
   when Traefik is recreated with another address on that network.

   ```bash
   docker network inspect frontend -f '{{(index .IPAM.Config 0).Subnet}}'
   ```

   | Dockhand variable | Value |
   | --- | --- |
   | `DB_HOST`, `DB_PORT` | Postgres address reachable from debian-02 and port (normally `5432`), as used by Paperless |
   | `DB_USER`, `DB_PASS` (password secret) | `mlflow` and the password from step 3 |
   | `S3_ACCESS_KEY`, `S3_SECRET_KEY` (both secret) | Exact values of `seaweedfs_mlflow_access_key` and `seaweedfs_mlflow_secret_key` |
   | `OIDC_CLIENT_ID`, `OIDC_CLIENT_SECRET` (client secret) | Values from the Authentik provider |
   | `MLFLOW_SECRET_KEY` (secret) | A separate persistent signing key generated with `openssl rand -hex 32` |
   | `MLFLOW_TRUSTED_PROXIES` (optional) | The inspected frontend CIDR. The default `172.16.0.0/12` covers Docker's 172.x bridge pools. Supply the actual CIDR for other pools or to narrow which peers can supply headers. |

   Deploy and wait for the service to become healthy. On first startup MLflow
   initializes the tracking database, and the OIDC plugin runs Alembic
   migrations in `mlflow_auth`.

6. **Verify login, tracking and storage.** From a client with access to the
   tracking URL, run both probes. Expect HTTP 200 and `status: ok` from the
   first, then `status: ready` with successful OIDC and auth database checks.

   ```bash
   curl -fsS https://mlops.home.sauers.link/health
   curl -fsS https://mlops.home.sauers.link/health/ready
   ```

   Sign in through Authentik at `https://mlops.home.sauers.link`. Open **User
   Profile → Tokens** (`/user`), create a personal access token with an expiry,
   and copy the `mlf_…` value when it is displayed. In Bash on the client:

   ```bash
   export MLFLOW_TRACKING_USERNAME='your-email@example.org'
   read -rs -p 'MLflow personal access token: ' MLFLOW_TRACKING_PASSWORD
   echo
   export MLFLOW_TRACKING_PASSWORD
   ```

   In that shell's Python environment, use MLflow 3.18.0, scikit-learn and
   `skops` (the default sklearn serialization format in this release).

   ```python
   import os
   import mlflow
   import mlflow.sklearn
   from sklearn.linear_model import LinearRegression

   mlflow.set_tracking_uri("https://mlops.home.sauers.link")
   mlflow.set_experiment(f"smoke-{os.environ['MLFLOW_TRACKING_USERNAME']}")
   with mlflow.start_run(run_name="deployment-check") as run:
       model = LinearRegression().fit([[0.0], [1.0]], [0.0, 2.0])
       mlflow.log_metric("slope", float(model.coef_[0]))
       mlflow.log_text("artifact round trip", "probe.txt")
       info = mlflow.sklearn.log_model(model, name="linear-model")
       assert run.info.artifact_uri.startswith("mlflow-artifacts:/")
       assert mlflow.artifacts.load_text(f"runs:/{run.info.run_id}/probe.txt") == "artifact round trip"
       print(run.info.experiment_id, run.info.run_id, info.model_id)
   ```

   Confirm the run, metric and logged model in MLflow. From the management VLAN
   open `https://s3-storage.mgmt.home.sauers.link:8888/buckets/mlflow/artifacts/`.
   Under the printed experiment ID, find `<run_id>/artifacts/probe.txt` and
   `models/<model_id>/artifacts/MLmodel`. Only the server needs the S3 credentials.

## Upgrades and backups

1. Update the version ARGs in `GitOps-Docker/mlflow/Dockerfile`, re-resolve
   their transitive pins in `constraints.txt` for the target Linux/Python
   version, and update the Compose image tag together. Check the target MLflow
   and plugin release notes for schema changes. Schedule the deployment so
   Dockhand picks up the revision after backup and migration.
2. Stop the tracking server. Complete and verify a Postgres backup of both
   databases and a TrueNAS snapshot of the SeaweedFS dataset. The debian-01
   backup stack archives `/opt/postgres/backup/pg_dumpall.sql`, which includes
   both databases and the role. The snapshot protects artifacts and model
   files. For disaster recovery, use corresponding backup points and the
   original Dockhand secrets.
3. If the target tracking schema requires migration, run `mlflow db upgrade`
   using the **new** image before restarting MLflow. For example, on debian-02
   in the target Git revision's `mlflow/` directory, set `NEW_IMAGE` to the new
   Compose tag and `DB_HOST` and `DB_PORT` to the stack settings. In Bash:

   ```bash
   docker build -t "${NEW_IMAGE:?}" . && (
     read -rs -p 'MLflow database password: ' PGPASSWORD || exit 1
     echo
     export PGPASSWORD
     docker run --rm --network frontend -e PGPASSWORD "$NEW_IMAGE" mlflow db upgrade \
       "postgresql+psycopg2://mlflow@${DB_HOST:?}:${DB_PORT:?}/mlflow?sslmode=require"
   )
   ```

   Check that the migration succeeded. The plugin migrates its own auth
   database at startup. Redeploy the Git stack and repeat the probes and
   artifact test. [MLflow upgrade guide](https://mlflow.org/docs/latest/self-hosting/migration/)

## Persistence options

SQLite keeps metadata in a file and needs a persistent volume. Postgres supports
concurrent clients and puts both databases under the existing `pg_dumpall` job.
Local artifact files need a host volume, and NFS needs a shared mount and file
permissions on the server. Proxied S3 keeps the container stateless, gives
clients one endpoint, and uses the existing TrueNAS dataset and snapshots.

For future CI jobs, use a dedicated service identity and short-lived OIDC
`client_credentials` bearer tokens. For k3s workloads, configure the plugin's
Kubernetes provider for projected ServiceAccount tokens with a dedicated
audience and scoped permissions. [Programmatic access](https://github.com/mlflow-oidc/mlflow-oidc-auth/blob/v11.7.1/docs/programmatic-access.md)
