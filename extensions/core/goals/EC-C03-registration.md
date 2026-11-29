# EC-C03 · Registration and name reuse

**Phase:** C — OTP application ownership. **Status:** proposed for review; unimplemented.

**Observable outcome:** Call a registered worker through a via name, reject a duplicate owner, observe deregistration after death and explicitly reuse the key.

**Direct prerequisites:** [EC-C01](EC-C01-application-supervision.md).

## Central question and sufficient foundations

What does registration promise when its owner dies? EC-C01 supplies application ownership, monitor references and a startup selector. This scenario does not depend on DynamicSupervisor or configuration compilation.

## Mechanism, baseline and controlled variation

Library/OTP: unique Registry associates a key with one process; `{:via, Registry, {RegistryName, key}}` is accepted by GenServer APIs. Registry.register returns the registry owner PID on success, not the registered caller PID. Dead registrations are eventually removed, and lookups can temporarily return dead PIDs; a successful lookup does not guarantee a later call succeeds.

The C03 application root uses :one_for_one with `Registry` (keys: :unique, partitions: 1, name: ElixirCore.C03.Registry), then one `ElixirCore.C03.Worker` whose child spec restart is :temporary. Worker is a tiny counter registered under literal key `"counter"`, initialized 0. Its start_link returns only after init. Temporary policy prevents automatic replacement so key reuse is an explicit action. Each scenario starts from a stopped target app and its own fresh observer reference.

Required matrix:

| Step | Predicted evidence |
| --- | --- |
| Ready worker; via get/set/get | 0, :ok, 5; Registry.lookup yields exactly `{old_pid, nil}` in a one-element list |
| Start a second worker with the same via name | GenServer.start_link returns `{:error, {:already_started, old_pid}}`; initial worker stays callable with state 5 |
| Separate process calls Registry.register on the same key | `{:error, {:already_registered, old_pid}}`; distinguish this from GenServer's return shape |
| Monitor then deliberately stop old worker with :normal | matching DOWN; temporary child is not restarted |
| Observe cleanup under a finite deadline | Registry.lookup eventually `[]`; do not require empty immediately upon DOWN |
| Explicitly start a new temporary child through the root | new PID differs; same via key now resolves to it; ready call gives 0 |
| Stop application | root, registry and replacement worker all terminate |

Use Supervisor.start_child with the original temporary worker child spec after removal. Inspect the root's children first if necessary; a temporary child's specification is removed when it terminates. Do not invent a new key or dynamically create atoms to avoid contention. If the key remains registered past the deadline, fail with that evidence.

## Future layout and commands

Use `lab/lib/ec_c03.ex`, `lab/examples/ec_c03.exs`, `lab/test/ec_c03_test.exs`; add only the :c03 root scenario. A scoped contender process is monitored and returns its duplicate result to the observer; it must never be mistaken for the application-owned worker. Use the shared extension application callback, not the original course's `lab/lib/lesson_043.ex`.

From the standalone repository root, after separate implementation authorization:

```sh
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=dev mix run --no-start examples/ec_c03.exs)
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=test mix test --no-start test/ec_c03_test.exs)
```

Use only the extension's dependency-free project/app `:elixir_core` and `ElixirCore` namespace. `--no-start` compiles/loads/configures but leaves the target stopped so the replay owns its lifecycle explicitly. These commands are proposals, not Stage B test results.

## Independent verification and cleanup

Assert both distinct duplicate return shapes, old/new PID relationships, lookup membership and actual successful calls. Bound cleanup observation with a monotonic deadline and scoped receive-after retries; this waits for a condition, not an assumed scheduler duration. A maximum 2-second failure guard is a test bound, not a Registry latency guarantee. Monitor before death; await the contender's exit; stop only the target app in after and restore scenario/observer environment. Retain no registration, linked fixture or stale reference. Never unregister another owner's key from the test process.

All lifecycle tests are serial (`async: false`). Execute lifecycle matrices in fresh replay subprocesses; the focused ExUnit test checks their structured observations and exit status against independent expectations. Never arm a VM-halting watchdog in the shared ExUnit runner. A startup message alone can precede completed init; follow it with a successful bounded call/owner inspection. Match references/PIDs by identity, never literal rendering. Normal scenarios and focused tests exit 0; deliberate uncaught subprocess failures exit nonzero. Expected OTP crash reports are captured separately from deterministic result values.

Future process verification must enforce a finite VM-level deadline as well as local call/receive deadlines. Before starting the scenario, each replay arms a tiny independent watchdog process that calls `System.halt(124)` after 15 seconds unless explicitly disarmed after cleanup. The watchdog lives outside the target application tree and is monitored; an unexpected watchdog death fails the replay. Focused tests launch the replay in an owned OS subprocess via `Port`, capture its exit status, and verify normal cleanup plus disarming. Port.close alone is not proof that an OS child terminated. The watchdog bounds the process experiment even if Application.stop or a supervisor call blocks; forced halt is a failed cleanup outcome, never a passing demonstration. A small failure-path test must prove the watchdog terminates a deliberately held scenario without leaving its VM alive. Compilation occurs before the replay and is not covered by this scenario deadline. No generic launcher is requested. This is future verification design, not permission for Stage B process experiments.

## Ordinary alternative, scope ceiling and stop

Pass PIDs directly when the caller already owns them; registration provides indirection, not uptime. Ceiling: one unique Registry, one key, one active worker, one bounded contender. No pubsub, partitions tutorial, distributed names, retry layer or atom creation. Stop when uniqueness, delayed cleanup and explicit reuse are separately observed.

## Versioned evidence and remaining uncertainty

Target: Elixir 1.19.5 / OTP 28.3.2. Matching Elixir/Mix source and installed OTP application/supervisor source support these lifecycle predictions. Runtime execution and watchdog cleanup remain unverified until later implementation. No exact scheduler order, latency bound, PID, logging format, terminate-callback guarantee on kill or cross-version promise is asserted. Test deadlines are failure guards, not runtime service guarantees.

- [Registry registrations](https://elixir.hexdocs.pm/1.19.5/Registry.html#module-registrations)
- [Registry register](https://elixir.hexdocs.pm/1.19.5/Registry.html#register/3)
- [via GenServer names](https://elixir.hexdocs.pm/1.19.5/GenServer.html#module-name-registration)
- [Supervisor children](https://elixir.hexdocs.pm/1.19.5/Supervisor.html#start_child/2)

[Goal inventory](README.md) · [Extension entry](../README.md)
