# sample-partner

A tiny, real example of **certifying an API integration in CI** with
[Junctivo](https://junctivo.com). This repo plays the part of a partner who integrates
with the ChannelRush channel-manager API: on every push, its
[`certify.yml`](.github/workflows/certify.yml) workflow re-certifies the integration
against the `channelrush-pms-core` suite using
[`Junctivo/certify-action`](https://github.com/Junctivo/certify-action).

A green check means the integration still conforms. A red one prints the exact fix
list — the remediation report — in the job summary.

## What's here

| Path | What it is |
|---|---|
| `.github/workflows/certify.yml` | Certifies on every push (the whole point) |
| `traffic/send-conformant-traffic.sh` | The reference requests a conformant integration makes |

## The workflow

```yaml
- uses: Junctivo/certify-action@v2.0.1
  with:
    suite: channelrush-pms-core
    pat: ${{ secrets.JUNCTIVO_PAT }}
    cli-version: v2.0.1
    capabilities: reservation_delivery=pull
    traffic-command: ./traffic/send-conformant-traffic.sh
```

That's the entire integration. The Action verifies and runs the pinned `junctivo` CLI,
starts a certification session, sends the repository's conformant reference traffic
inside that window, waits for the verdict, and — on failure — posts the
remediation report to the build summary and fails the step.

## Setup (to run it yourself)

1. In the Junctivo partner portal, create an access token with the `sessions:write`
   and `sessions:read` scopes.
2. Add it as `JUNCTIVO_PAT`. Add the partner's cert gateway base URL and gateway key as
   `JUNCTIVO_GATEWAY_URL` and `JUNCTIVO_GATEWAY_KEY` (and `JUNCTIVO_URL` for a non-default
   Portal API).
3. Push. The `certify` workflow runs.

The workflow fails closed when credentials are absent. Forks must configure their
own secrets or disable the workflow explicitly; a green check always means a real verdict.

## What "conformant" means here

The script reads the live challenge brief, learns room mappings from `/settings`, and
drives every applicable `channelrush-pms-core` scenario: connection, ARI updates,
month pull, idempotent resend, full-year efficiency, batching, reservation pickup and
confirmation, and rejection discipline. Break a payload and the next certification
fails with a remediation report telling you precisely what to fix.

## Learn more

- [Certification in CI](https://junctivo.com/docs/certification-in-ci) — the full story
- [`Junctivo/cli`](https://github.com/Junctivo/cli) — the CLI under the Action
- [`Junctivo/certify-action`](https://github.com/Junctivo/certify-action) — the Action

## License

Apache-2.0.
