# CI execution time

One conditional win in `.github/workflows/test.yml`. Group pull request runs by workflow and PR number and cancel an in-progress run on a newer revision. Give push events unique groups to preserve branch checks.

The warm local median for `make test` is 2.093266 seconds on Emacs 30.1. Cancelling before all four test steps saves an estimated 8.373 runner-seconds per obsolete matrix if each version takes the local median. One remaining full step represents 2.093 seconds. With no overlap the saving is zero. These estimates exclude queue time, checkout, tool setup and dependency installation. Hosted timings are unavailable.

The matrix covers 26.1, 30.2, 31.1 and snapshot. The two test conditions are mutually exclusive. Each job builds once. A same-repository PR can trigger both push and PR checks, which can target different revisions. Keep both triggers. There is no explicit job timeout. Set a limit based on hosted cold runs before enforcing it. A timeout saves zero seconds on healthy runs.

Keg uses a shallow clone. There is no explicit dependency cache or source build of a CI tool in the workflow. Keg dependencies vary by Emacs version and the checkout tracks Keg HEAD. Cache savings are unmeasured. No project Nix or Cargo build or forced single-job flag applies. All three action references use release tags listed in actions.lock. No workflow edits or lock refresh required.
