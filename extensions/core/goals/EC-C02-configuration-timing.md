# EC-C02 · Configuration timing and visibility

**Phase:** C — OTP application ownership. **Status:** proposed for review; unimplemented.

**Observable outcome:** Show independently captured compile-time and startup values alongside a live per-call lookup, and isolate a stale-build mismatch.

**Direct prerequisites:** [EC-C01](EC-C01-application-supervision.md).

## Central question and sufficient foundations

Which value changes when configuration is changed after compilation or startup? EC-C01 supplies the actual application lifecycle and its scenario selector; the goal introduces compile_env and the Mix load order without requiring registration/dynamic supervision.

## Mechanism, baseline and controlled variation

Language/Mix/OTP: `Application.compile_env/3` is a module-body macro that records a compile-time dependency. A value stored in a worker's init state is a startup snapshot; `Application.get_env/3` inside each call reads current environment. Runtime application environment is VM-global; it is not an automatic subscriber/update system.

Add extension-only config/config.exs with `import Config`: key :compiled_marker is :build unless `System.get_env("ELIXIR_CORE_COMPILED") == "changed"`, in which case :changed; key :live_marker is :config. Runtime config sets only :live_marker to :runtime. This explicit environment switch selects fixed literal test values; no secrets or dynamic atom conversion. Module `ElixirCore.C02` captures :compiled_marker using compile_env. In the C02 scenario worker init reads :live_marker once; `snapshot/1` returns `{compiled_marker, startup_marker, Application.get_env(:elixir_core, :live_marker)}`.

Source-verified Mix 1.19.5 order: CLI loads config/config.exs; app.start calls app.config; app.config calls compile (including .app load and compile_env validation), then loads runtime.exs; only after that can app.start start the target. `--no-start` still performs app.config, so runtime.exs is loaded before the replay starts. This is Mix behavior, not a universal OTP boot/release order.

Successful run matrix (one fresh VM and fresh build):

| Point | Expected observations |
| --- | --- |
| Script entry after Mix --no-start | target stopped; :live_marker already :runtime; compiled getter :build |
| Start :c02 scenario | snapshot `{:build, :runtime, :runtime}` |
| put_env live_marker=:override after startup | snapshot `{:build, :runtime, :override}` |
| Stop/start target without rerunning Mix tasks | snapshot `{:build, :override, :override}`; config files were not replayed by Application.start |
| Final cleanup | target stopped; changed keys restored |

Controlled stale-build negative: compile first with ELIXIR_CORE_COMPILED unset into a dedicated build root. In a second fresh Mix invocation use ELIXIR_CORE_COMPILED=changed and `--no-compile` against that same artifact. Config selects :changed while stored compile_env remains :build. Mix Compile.All loads the .app and rejects the mismatch with a nonzero status and a compile/runtime environment mismatch category, before the example starts. Do not disable validation. Do not claim that changing an arbitrary key via put_env continuously triggers validation, or that runtime.exs overrides necessarily get checked at the later point.

## Future layout and commands

Use `lab/lib/ec_c02.ex`, `lab/examples/ec_c02.exs`, `lab/test/ec_c02_test.exs`; add only this C02 scenario to the extension application/root, plus `lab/config/config.exs` and `lab/config/runtime.exs`. No config files are created in Stage B. The independent stale-build replay, from repository root after authorization, is:

```sh
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT ELIXIR_CORE_COMPILED && MIX_ENV=dev MIX_BUILD_ROOT=_build/ec_c02_mismatch mix compile)
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && ELIXIR_CORE_COMPILED=changed MIX_ENV=dev MIX_BUILD_ROOT=_build/ec_c02_mismatch mix run --no-start --no-compile examples/ec_c02.exs)
```

The first command requires a previously nonexistent owned `_build/ec_c02_mismatch` directory; a future verifier must allocate a unique equivalent root if it already exists, rather than overwrite unknown output. The second command intentionally exits nonzero before replay. Normal commands below must run with ELIXIR_CORE_COMPILED unset.

From the standalone repository root, after separate implementation authorization:

```sh
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT ELIXIR_CORE_COMPILED && MIX_ENV=dev mix run --no-start examples/ec_c02.exs)
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT ELIXIR_CORE_COMPILED && MIX_ENV=test mix test --no-start test/ec_c02_test.exs)
```

Use only the extension's dependency-free project/app `:elixir_core` and `ElixirCore` namespace. `--no-start` compiles/loads/configures but leaves the target stopped so the replay owns its lifecycle explicitly. These commands are proposals, not Stage B test results.

## Independent verification and cleanup

Compare all three values at each lifecycle point against literal expected tuples; inspect config files and stored compile_env metadata, not only stdout. Readiness and cleanup follow the actual application boundary. Save/restore the presence and values of :compiled_marker, :live_marker, :scenario and :observer; use serial tests. Isolate the stale-build case in two bounded OS subprocesses and ensure the second cannot silently recompile. Delete only the dedicated build directory created by this future verifier after it settles; preserve ordinary extension build artifacts. No dependencies or cross-project cache deletion.

All lifecycle tests are serial (`async: false`). Execute lifecycle matrices in fresh replay subprocesses; the focused ExUnit test checks their structured observations and exit status against independent expectations. Never arm a VM-halting watchdog in the shared ExUnit runner. A startup message alone can precede completed init; follow it with a successful bounded call/owner inspection. Match references/PIDs by identity, never literal rendering. Normal scenarios and focused tests exit 0; deliberate uncaught subprocess failures exit nonzero. Expected OTP crash reports are captured separately from deterministic result values.

Future process verification must enforce a finite VM-level deadline as well as local call/receive deadlines. Before starting the scenario, each replay arms a tiny independent watchdog process that calls `System.halt(124)` after 15 seconds unless explicitly disarmed after cleanup. The watchdog lives outside the target application tree and is monitored; an unexpected watchdog death fails the replay. Focused tests launch the replay in an owned OS subprocess via `Port`, capture its exit status, and verify normal cleanup plus disarming. Port.close alone is not proof that an OS child terminated. The watchdog bounds the process experiment even if Application.stop or a supervisor call blocks; forced halt is a failed cleanup outcome, never a passing demonstration. A small failure-path test must prove the watchdog terminates a deliberately held scenario without leaving its VM alive. Compilation occurs before the replay and is not covered by this scenario deadline. No generic launcher is requested. This is future verification design, not permission for Stage B process experiments.

## Ordinary alternative, scope ceiling and stop

Pass configuration explicitly to functions or startup arguments when possible. Environment lookup is demonstrated only to reveal timing/global visibility. Ceiling: two configuration keys plus C01's two scenario keys, one worker snapshot and one mismatch. No release provider, reload service, secrets, dynamic configuration framework or deployment. Stop when timing tuples and deliberate stale-build rejection have independent evidence.

## Versioned evidence and remaining uncertainty

Target: Elixir 1.19.5 / OTP 28.3.2. Matching Elixir/Mix source and installed OTP application/supervisor source support these lifecycle predictions. Runtime execution and watchdog cleanup remain unverified until later implementation. No exact scheduler order, latency bound, PID, logging format, terminate-callback guarantee on kill or cross-version promise is asserted. Test deadlines are failure guards, not runtime service guarantees.

- [compile environment](https://elixir.hexdocs.pm/1.19.5/Application.html#compile_env/3)
- [runtime lookup](https://elixir.hexdocs.pm/1.19.5/Application.html#get_env/3)
- [Mix config loading](https://mix.hexdocs.pm/1.19.5/Mix.Tasks.Loadconfig.html)
- [app config](https://mix.hexdocs.pm/1.19.5/Mix.Tasks.App.Config.html)
- [compile validation source](https://github.com/elixir-lang/elixir/blob/v1.19.5/lib/mix/lib/mix/tasks/compile.all.ex)

[Goal inventory](README.md) · [Extension entry](../README.md)
