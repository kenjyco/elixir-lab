# EC-C04 · Dynamic child ownership

**Phase:** C — OTP application ownership. **Status:** proposed for review; unimplemented.

**Observable outcome:** Add children at runtime and distinguish explicit removal from abnormal exits under temporary and restarting policies.

**Direct prerequisites:** [EC-C01](EC-C01-application-supervision.md).

## Central question and sufficient foundations

Does every child death produce a replacement? EC-C01 supplies the application-owned root and monitors. This scenario uses unnamed worker PIDs, so it does not need Registry or C03.

## Mechanism, baseline and controlled variation

Library/OTP: DynamicSupervisor supports only :one_for_one internally; children are supplied with start_child at runtime. Its child spec :id is required but ignored for uniqueness, and which_children reports :undefined IDs. start_child returns the child's {:ok, pid} (or info tuple); :ignore and startup error do not add a child. Explicit terminate_child removes its dynamic specification and returns :ok or `{:error, :not_found}`; restart policy governs spontaneous exits, not explicit removal.

The C04 application root has one permanent DynamicSupervisor, name ElixirCore.C04.Dynamic, shutdown :infinity, root strategy :one_for_one. DynamicSupervisor max_children=2, max_restarts=3, max_seconds=5. A minimal unnamed counter initializes 0, supports get/set, crash with reason :ec_c04_failure and normal stop. Its start args include observer/ref so each new incarnation announces itself. All worker specs use shutdown 1000 and type :worker; no blocking terminate callback.

Independent cases, each from an empty dynamic supervisor:

| Case | Inputs and stable evidence |
| --- | --- |
| Admission/ignored IDs | start two temporary workers with identical :id; distinct PIDs, active/specs/workers=2 and supervisors=0; third start returns `{:error, :max_children}` |
| Explicit termination | permanent child, set 5, terminate_child -> :ok; DOWN; settled active/specs=0, which_children=[]; repeated termination -> not_found |
| Temporary abnormal exit | crash temporary child; DOWN; settled counts 0, no retained spec |
| Permanent abnormal exit | crash permanent child after set 5; new ready PID, state 0, settled active/specs=1 |
| Transient normal exit | normal stop transient child; settled active/specs=0 |
| Transient abnormal exit | crash transient child after set 5; new ready PID, state 0, active/specs=1 |

A child DOWN can reach the observer before DynamicSupervisor processes the corresponding exit. Wait for the positive settled count or replacement readiness under a deadline; do not use one immediate count as proof. With no remaining spec and no external start requests, an empty supervisor establishes no replacement is scheduled by this policy. Avoid a timed absence-only assertion.

## Future layout and commands

Use `lab/lib/ec_c04.ex`, `lab/examples/ec_c04.exs`, `lab/test/ec_c04_test.exs`; add only the :c04 application/root scenario. Keep policy subcases bounded and reset by explicit child termination or application stop/start between cases, so restart intensity accumulated in one case cannot pollute another. No Registry or config files required.

From the standalone repository root, after separate implementation authorization:

```sh
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=dev mix run --no-start examples/ec_c04.exs)
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=test mix test --no-start test/ec_c04_test.exs)
```

Use only the extension's dependency-free project/app `:elixir_core` and `ElixirCore` namespace. `--no-start` compiles/loads/configures but leaves the target stopped so the replay owns its lifecycle explicitly. These commands are proposals, not Stage B test results.

## Independent verification and cleanup

Assert returned shapes, PID sets, active/spec counts and state after readiness; use which_children as independent membership evidence. Monitor each child before failure and match its own ref/reason. Ordinary get/set calls use a 1000 ms timeout. DynamicSupervisor APIs may wait internally without a timeout; an independent VM watchdog guards the scenario. Stop target app in after, await root/dynamic/worker deaths and restore environment. Do not stop a live permanent worker as cleanup without removing its spec or stopping its owner.

All lifecycle tests are serial (`async: false`). Execute lifecycle matrices in fresh replay subprocesses; the focused ExUnit test checks their structured observations and exit status against independent expectations. Never arm a VM-halting watchdog in the shared ExUnit runner. A startup message alone can precede completed init; follow it with a successful bounded call/owner inspection. Match references/PIDs by identity, never literal rendering. Normal scenarios and focused tests exit 0; deliberate uncaught subprocess failures exit nonzero. Expected OTP crash reports are captured separately from deterministic result values.

Future process verification must enforce a finite VM-level deadline as well as local call/receive deadlines. Before starting the scenario, each replay arms a tiny independent watchdog process that calls `System.halt(124)` after 15 seconds unless explicitly disarmed after cleanup. The watchdog lives outside the target application tree and is monitored; an unexpected watchdog death fails the replay. Focused tests launch the replay in an owned OS subprocess via `Port`, capture its exit status, and verify normal cleanup plus disarming. Port.close alone is not proof that an OS child terminated. The watchdog bounds the process experiment even if Application.stop or a supervisor call blocks; forced halt is a failed cleanup outcome, never a passing demonstration. A small failure-path test must prove the watchdog terminates a deliberately held scenario without leaving its VM alive. Compilation occurs before the replay and is not covered by this scenario deadline. No generic launcher is requested. This is future verification design, not permission for Stage B process experiments.

## Ordinary alternative, scope ceiling and stop

Use a static Supervisor for a fixed child set; choose DynamicSupervisor when instances arrive at runtime. Ceiling: at most two concurrent workers, one dynamic owner and the six listed cases. No pools, partitioning, custom scheduler, persistence, restart-intensity stress or production availability promise. Stop when explicit termination and all named restart policies have independent settled-state evidence.

## Versioned evidence and remaining uncertainty

Target: Elixir 1.19.5 / OTP 28.3.2. Matching Elixir/Mix source and installed OTP application/supervisor source support these lifecycle predictions. Runtime execution and watchdog cleanup remain unverified until later implementation. No exact scheduler order, latency bound, PID, logging format, terminate-callback guarantee on kill or cross-version promise is asserted. Test deadlines are failure guards, not runtime service guarantees.

- [DynamicSupervisor](https://elixir.hexdocs.pm/1.19.5/DynamicSupervisor.html)
- [child policies](https://elixir.hexdocs.pm/1.19.5/Supervisor.html#module-child-specification)
- [dynamic source](https://github.com/elixir-lang/elixir/blob/v1.19.5/lib/elixir/lib/dynamic_supervisor.ex)

[Goal inventory](README.md) · [Extension entry](../README.md)
