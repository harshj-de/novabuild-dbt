# novabuild-dbt
dbt Analytics Engineering project on NovaBuild insurance data
# NovaBuild dbt — Construction Insurance Analytics

![pr-slimci](https://github.com/harshj-de/novabuild-dbt/actions/workflows/pr-slimci.yml/badge.svg)
![prod-build](https://github.com/harshj-de/novabuild-dbt/actions/workflows/prod-build.yml/badge.svg)

A production-style dbt project on Snowflake for a commercial construction insurance program (OCIP/CCIP wrap programs): contractor compliance, certificate-of-insurance (COI) verification, safety incidents and claims.

**Stack:** dbt Core 1.12 · Snowflake · GitHub Actions · dbt_utils · dbt_expectations

## Business context

In a wrap program, the project owner buys one insurance policy covering every contractor on site. Underwriters need to know which contractors are safe (EMR), compliant (valid COIs) and in good standing (tier) — and what a contractor's tier was on the day of a claim. This project turns 21 raw source tables (~76,500 rows) into tested, documented marts that answer those questions.

## Architecture

```
RAW (21 sources)
  └── staging (ephemeral)      clean, rename, cast — one model per source
        └── intermediate        int_contractor_risk_features (EMR, incidents last 12m, COI failure rate)
              └── marts
                    ├── risk     dim_contractors (contracted), fct_coi_verifications, fct_coi_verifications_monthly,
                    │            fct_safety_incidents, active-contractor marts, tier-by-state pivot
                    └── finance  fct_claims, fct_claims_all (current + legacy archive, surrogate key)
snapshots: scd_contractors (SCD2 history of tier and EMR)
exposures: COI compliance dashboard (Power BI), risk scoring API (FastAPI)
```

| Layer | Materialization | Purpose |
|---|---|---|
| Staging | ephemeral | One-to-one with sources; type casting and renames |
| Intermediate | view | Business logic combined across sources |
| Marts | table / incremental / microbatch | Consumer-facing facts and dimensions |

## Environments and CI/CD

| Target | Schema | Used by |
|---|---|---|
| dev | `DBT_<name>` (per developer / per PR) | Local development, CI |
| staging | `STAGING` | Reserved for a gated release flow |
| prod | `PROD` | Production; built only by CI |

Credentials are never committed: `_prod_profiles/profiles.yml` reads them with `env_var()`, and the password uses the `DBT_ENV_SECRET_` prefix so it is masked in logs.

**GitHub Actions**

- **pr-slimci** — on every pull request: governance check, then Slim CI (`dbt build --select state:modified+ --state <prod manifest> --defer`) in a `DBT_PR_<n>` schema. Only changed models and their downstream are built; everything else is read from production.
- **prod-build** — on merge to main: builds prod and publishes `manifest.json` as the state for Slim CI. A scheduled run at 06:00 US Central does a full refresh. A failed build opens a GitHub issue with a link to the logs.
- **pr-cleanup** — when a PR closes: drops its `DBT_PR_<n>` schemas (guarded macro that refuses to touch non-dev schemas).

## Testing strategy

| Layer | Tests |
|---|---|
| Sources | not_null + unique on keys; freshness SLAs per feed (COI 1h/4h, contractors 24h/48h, claims 7d/14d) |
| Staging | not_null + unique on every PK; accepted_values on tier and verification result |
| Marts | relationships (facts → dimensions); enforced contract on dim_contractors |
| Business rules | singular tests (no negative revenue; Preferred tier with EMR > 1.2 — warn ratchet, store_failures) |
| Distributions | dbt_expectations: EMR hard bound 0–10 (error), business band 0.5–3.0 (warn) |
| Logic | unit tests on the risk features model (window boundaries, nulls, rounding) |
| Governance | every `business_critical` model must have unique + not_null — enforced by a macro in CI |

## Key design decisions

- **Claims have no contractor_id.** A wrap policy covers the whole project, so claims link to projects. "Recent claims per contractor" is measured as safety incidents, which name the contractor; joining through enrollments would fan out claims.
- **Contract + versions on dim_contractors.** Changing EMR to text was blocked by the contract. A v2 was published, assessed against its consumers (all numeric), and retired before release.
- **Incremental strategies side by side.** Merge with a 7-day lookback (`fct_coi_verifications`) vs microbatch with monthly batches and lookback 1 (`fct_coi_verifications_monthly`).
- **Schema evolution by risk level.** `on_schema_change='fail'` on critical facts; `sync_all_columns` where the model is the source of truth (`fct_safety_incidents`).
- **SCD2 snapshot** with the check strategy, because the source has no `updated_at`.

## Findings surfaced by tests

- 189 Preferred-tier contractors have EMR above 1.2 — tier and safety record are uncorrelated in the source.
- 34 active contractors have no COI verification on record.

## Run it locally

```bash
python -m venv .venv && source .venv/bin/activate      # Windows: .venv\Scripts\Activate.ps1
pip install dbt-core==1.12.5 dbt-snowflake==1.12.5
cd novabuild_dbt
dbt deps
dbt build                                   # dev target, your own schema
dbt docs generate && dbt docs serve         # browse lineage and documentation
```

Set `SNOWFLAKE_ACCOUNT`, `SNOWFLAKE_USER`, `DBT_ENV_SECRET_SNOWFLAKE_PASSWORD` and `DBT_ENV_NAME`, then use `--profiles-dir _prod_profiles`, or configure your own `~/.dbt/profiles.yml`.

## Repository layout

```
.github/workflows/      prod-build, pr-slimci, pr-cleanup
pyproject.toml          pinned dbt versions for CI
novabuild_dbt/
  models/               staging, intermediate, marts (risk, finance), sources, exposures
  snapshots/            scd_contractors
  seeds/                contractor_trade_reference
  tests/                singular business-rule tests
  macros/               get_active_contractors, drop_dev_schemas, check_business_critical_tests
  _prod_profiles/       secret-free profiles (env_var)
```