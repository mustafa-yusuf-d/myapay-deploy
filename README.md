# MyaPay Deploy

A small Flask API with a Postgres database, deployed to AWS EC2 by a GitHub Actions pipeline. It builds and scans one Docker image, deploys it to **staging**, then to **production** after a manual approval. Each deploy ends with a smoke test, and a manual rollback workflow can restore the last good version.

## How the pipeline works

**On a pull request** (`python-ci.yml`)
1. `test` (unit tests) and `lint` run in parallel.
2. `docker-build` waits for both, builds the image and scans it with Trivy. It does **not** log in to the registry or push on pull requests.
3. All three are required status checks. A ruleset on `main` requires a pull request and these checks, and blocks force-pushes. There is no bypass list.

**After a merge to `main`**
1. The same three jobs run, and `docker-build` pushes the image to GHCR as `sha-<first 7 characters of the commit>`.
2. `deploy to AWS` (the `staging` environment) logs in to AWS with OIDC, then sends a script to the staging instance through SSM Run Command. The script fetches the compose file and the migration at the exact commit, pulls the image, starts the containers and waits for them to be healthy. It then applies the migration, runs the smoke test and records the image tags.
3. `deploy to production` needs the staging deploy to pass, then waits for a **manual approval**. It runs the same steps against the production instance and deploys the **same image**, not a rebuild.

**Smoke test:** `curl` calls `/customers` on the instance itself, with retries. The route reads from Postgres, so a pass proves the API and the database work together. A failure fails the job, and production is skipped when staging fails.

## Repository contents
- `.github/workflows/python-ci.yml`: the pipeline above
- `.github/workflows/rollback.yml`: the manual rollback
- `docker-compose.workload.yml`: the API and Postgres containers used on the instances
- `migrations/`: the database schema (`CREATE TABLE IF NOT EXISTS`, safe to run on every deploy)
- `Dockerfile`, the API code, `requirements` files and the unit tests

## Security design
- **No stored AWS keys.** GitHub's short-lived identity token is exchanged for temporary AWS credentials (OIDC).
- **Each environment has its own role.** The trust policy only accepts logins from this repository (by its permanent IDs) and from that environment. Each role can send commands to **its own instance only** (the `AWS-RunShellScript` document) and read command results.
- **Production** requires a reviewer and is limited to `main`.
- **Database credentials** live in a hand-made `.env` on each instance (`chmod 400`). They are never committed or sent through the pipeline.
- **Network:** the API port allows only the developer's IP. There is no public access and no TLS.

## Rollback
Run **Rollback** from `main` in the Actions tab and choose an environment. Production asks for approval. Each instance keeps three small files in `/home/ubuntu/myapay`:
- `deployed_tag`: what is running
- `current_tag`: the last version that passed its smoke test
- `previous_tag`: the good version before that

If `deployed_tag` differs from `current_tag`, the last deploy failed its smoke test and the rollback redeploys `current_tag`. Otherwise it redeploys `previous_tag`. It then re-runs the smoke test. It restores the **image only**, not the compose file, the database schema or the data. It is not meant for a deploy that failed before the containers started, because the old version is still running then.

## Setting it up from scratch
**AWS**
- An IAM identity provider for GitHub (`token.actions.githubusercontent.com`, audience `sts.amazonaws.com`).
- A pipeline role per environment, with the trust conditions above and permissions for `ssm:SendCommand` (scoped to that instance and the document) and `ssm:GetCommandInvocation`.
- Two Ubuntu instances with an instance role carrying `AmazonSSMManagedInstanceCore`, so they appear as SSM managed nodes. Security groups allow the API port from the developer's IP only.

**On each instance**
- Docker and the Compose plugin installed, and the folder `/home/ubuntu/myapay`.
- A `.env` file in it with the database credentials, the API port and a deploy label. See `docker-compose.workload.yml` for the variable names.

**GitHub**
- Environments `staging` and `production`. For each, set the secrets `AWS_ROLE_ARN` and `INSTANCE_ID` and the variable `AWS_REGION`. Production gets a required reviewer and a `main`-only branch rule.
- A public GHCR package, so the instances can pull without logging in.
- The ruleset on `main`.

## Known limitations and trade-offs
- One instance per environment: a single point of failure, with no load balancer, and scaling out means changing the workflow.
- Credentials sit in a file on each instance. Parameter Store or Secrets Manager is the upgrade path.
- No database backups. The data lives in a Docker volume on one instance.
- Infrastructure was created by hand, so it is not reproducible. Infrastructure as code is the next step.
- `GetCommandInvocation` cannot be scoped to one instance, so it is account-wide (read-only). `AWS-RunShellScript` allows arbitrary commands as root on its instance.
- Staging and production share one AWS account.
- Production approval allows self-review, because there is one maintainer.
- No automatic rollback, and the rollback restores the image only.
- The migration is a single idempotent file, with no tool tracking applied migrations.
- The smoke test checks one read-only route.
- The API runs on a non-standard port with no TLS. A public deployment would add a reverse proxy and certificates.
- Instances are patched by hand.
- The backup-timestamp route is not available in the deployed setup, because its runtime mount was removed.
