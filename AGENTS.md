# AGENTS.md — repo conventions for `Junctivo/sample-partner`

This repo is the **CI-mode dogfood** for [Junctivo](https://junctivo.com): a minimal,
realistic example of a partner certifying their integration on every push with
[`Junctivo/certify-action`](https://github.com/Junctivo/certify-action). It is public,
Apache-2.0, and a marketing surface — **no platform-internal references, no secrets,
no tenant data**; the README is the front door and its quality is a deliverable.

## The one rule that governs this repo

**Keep it minimal and keep it green.** This is a teaching example: the smallest thing
that shows "certification is a CI step." Do not grow it into a real product. The only
moving parts are the `certify.yml` workflow and the reference traffic script. If a
change adds complexity that doesn't make the example clearer, don't.

## What it demonstrates

- Wiring `Junctivo/certify-action` into a push-triggered workflow.
- Passing a suite slug and a PAT secret.
- Reading the remediation report from the job summary on failure.

The reference requests (`traffic/send-conformant-traffic.sh`) show, in plain curl,
exactly what a conformant integration sends through the Junctivo gateway.

## Conventions

- The workflow guards on a mapped `env.JUNCTIVO_PAT` so a fork without credentials still
  gets a green, skipped run — never a red X for missing secrets.
- Pin `cli-version` to a released tag so the dogfood is reproducible.
- No secrets in the repo. `JUNCTIVO_PAT` / `JUNCTIVO_URL` come from repository secrets.

## Green forever

This repo's own certification runs against a live Junctivo (via secrets), so its green
depends on that environment. The **hermetic, always-green** guarantee for the CLI's
pass/fail contract lives in the platform's `CiModeCertificationTests` — this repo is
the human-facing demonstration, that test is the proof.
