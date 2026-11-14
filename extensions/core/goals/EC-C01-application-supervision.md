# EC-C01 · Application-owned supervision

**Phase:** C — OTP application ownership. **Status:** proposed for review; unimplemented.

**Observable outcome:** Load application metadata without starting its tree, then start, monitor, stop and repeat the application-owned lifecycle.

**Direct prerequisites:** [EC-A03](EC-A03-module-evaluation-and-attributes.md), [EC-B01](EC-B01-behaviours.md), [O043](../../../goals/043-supervision.md).

## Central question and sufficient foundations

Who owns the supervisor when an OTP application starts? EC-A03 supplies module evaluation and configuration timing foundations, EC-B01 supplies behaviour callbacks, and O043 supplies supervision, monitoring and readiness. The new application boundary is taught here; neither C02 nor an original application callback is required.

## Mechanism, baseline and controlled variation

Mix/OTP: a compiled .app resource contains metadata; loading it is different from starting its Application callback. `Application.load/1` does not load all modules or start the supervision tree. `Application.stop/1` stops the application but leaves its metadata loaded. `ensure_all_started/2` also starts needed dependencies; use `type: :temporary` so a failed target root does not shut down the whole VM.

Before implementation of this goal, extend only the future extension mix.exs with `application/0` specifying `mod: {ElixirCore.Application, []}`. Its callback uses `use Application`, implements start/2, starts and links `ElixirCore.Root`, returning its {:ok, pid}. Root's C01 scenario has one permanent counter child initialized to 0 and strategy :one_for_one. The root belongs to the application master, not an ExUnit fixture or replay starter. The worker exposes get/set and bounded init/readiness acknowledgements, with type :worker, shutdown 1000 and no blocking terminate callback; no persistence.

C01 also defines the minimal future scenario mechanism so later C goals remain independent: while the target app is stopped, the replay sets only `Application.put_env(:elixir_core, :scenario, :c01)` and `:observer` to `{self(), fresh_ref}`. The callback reads these at startup. C01 knows only c01; later authorized goals add their own branches. This small selector is not the compile/start/per-call configuration lesson. Each run restores the prior presence/value of both keys.

Required lifecycle matrix:

| Step | Evidence and predicted result |
| --- | --- |
| Enter via Mix --no-start | .app may already be loaded; target absent from which_applications; no Root/counter PID |
| Explicit load | :ok if unloaded, or `{:error, {:already_loaded, :elixir_core}}` if Mix loaded it; .app :mod points to callback; still no tree |
| Set scenario/observer, ensure_all_started temporary | `{:ok, started_apps}` including :elixir_core on this first startup; root and child readiness acknowledgements |
| Call counter | get 0, set 5 returns :ok, get 5 |
| Monitor root/child, stop application | :ok; both monitored PIDs die; target absent from started apps, still present in loaded apps |
| Start it again | new root and child PIDs, counter returns 0; no reuse of volatile 5 |
| Final stop | target stopped, all owned monitors settled |

Readiness requires both an init message with the current reference and a successful synchronous call. Do not assert exact started dependency lists or shutdown-log order. If an app is unexpectedly already started before the test, fail the ownership precondition instead of stopping another caller's tree.

## Future layout and commands

Future source: `lab/lib/elixir_core/application.ex`, `lab/lib/elixir_core/root.ex`, `lab/lib/ec_c01.ex` (counter and narrow scenario coordinator), `lab/examples/ec_c01.exs`, `lab/test/ec_c01_test.exs`. Update only the extension `lab/mix.exs`; this is a later C-stage action, not Stage B permission. C tests use async: false and do not start the target in test_helper. No test-owned substitute root is acceptable.

From the standalone repository root, after separate implementation authorization:

```sh
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=dev mix run --no-start examples/ec_c01.exs)
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=test mix test --no-start test/ec_c01_test.exs)
```

Use only the extension's dependency-free project/app `:elixir_core` and `ElixirCore` namespace. `--no-start` compiles/loads/configures but leaves the target stopped so the replay owns its lifecycle explicitly. These commands are proposals, not Stage B test results.

## Independent verification and cleanup

Independently inspect application metadata and started-app membership; observe both root and child monitors for each cycle; compare new identities and reset state. Check ownership through the callback/.app declaration plus absence before startup and death on application stop. Execute the replay twice in separate VMs; inside each, run two start/stop cycles. Stop only :elixir_core in after; never stop :elixir, :logger, :kernel or :stdlib because ensure_all_started reported them. Restore scenario/observer keys to their original presence/value, then demonitor/flush only owned references. No module purge or application unload is required.

All lifecycle tests are serial (`async: false`). Execute lifecycle matrices in fresh replay subprocesses; the focused ExUnit test checks their structured observations and exit status against independent expectations. Never arm a VM-halting watchdog in the shared ExUnit runner. A startup message alone can precede completed init; follow it with a successful bounded call/owner inspection. Match references/PIDs by identity, never literal rendering. Normal scenarios and focused tests exit 0; deliberate uncaught subprocess failures exit nonzero. Expected OTP crash reports are captured separately from deterministic result values.

Future process verification must enforce a finite VM-level deadline as well as local call/receive deadlines. Before starting the scenario, each replay arms a tiny independent watchdog process that calls `System.halt(124)` after 15 seconds unless explicitly disarmed after cleanup. The watchdog lives outside the target application tree and is monitored; an unexpected watchdog death fails the replay. Focused tests launch the replay in an owned OS subprocess via `Port`, capture its exit status, and verify normal cleanup plus disarming. Port.close alone is not proof that an OS child terminated. The watchdog bounds the process experiment even if Application.stop or a supervisor call blocks; forced halt is a failed cleanup outcome, never a passing demonstration. A small failure-path test must prove the watchdog terminates a deliberately held scenario without leaving its VM alive. Compilation occurs before the replay and is not covered by this scenario deadline. No generic launcher is requested. This is future verification design, not permission for Stage B process experiments.

## Ordinary alternative, scope ceiling and stop

A manually owned supervisor is enough for a scoped fixture; an Application gives the runtime explicit lifecycle ownership of the tree. Ceiling: one callback, one root, one counter, two cycles. No release, umbrella, services, boot daemon or original-project startup change. Stop when load/start/stop/restart and ownership are separately proved.

## Versioned evidence and remaining uncertainty

Target: Elixir 1.19.5 / OTP 28.3.2. Matching Elixir/Mix source and installed OTP application/supervisor source support these lifecycle predictions. Runtime execution and watchdog cleanup remain unverified until later implementation. No exact scheduler order, latency bound, PID, logging format, terminate-callback guarantee on kill or cross-version promise is asserted. Test deadlines are failure guards, not runtime service guarantees.

- [Application lifecycle](https://elixir.hexdocs.pm/1.19.5/Application.html)
- [Supervisor](https://elixir.hexdocs.pm/1.19.5/Supervisor.html)
- [Mix application configuration](https://mix.hexdocs.pm/1.19.5/Mix.Tasks.App.Config.html)
- [Mix no-start](https://mix.hexdocs.pm/1.19.5/Mix.Tasks.App.Start.html)
- [OTP application source](https://github.com/erlang/otp/blob/OTP-28.3.2/lib/kernel/src/application.erl)

[Goal inventory](README.md) · [Extension entry](../README.md)
