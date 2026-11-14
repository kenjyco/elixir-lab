# EC-C05 · Replacement, lost specifications and availability

**Phase:** C — OTP application ownership. **Status:** proposed for review; unimplemented.

**Observable outcome:** Distinguish worker replacement, intentional removal, dynamic-specification loss and application termination without claiming continuous availability.

**Direct prerequisites:** [EC-C03](EC-C03-registration.md), [EC-C04](EC-C04-dynamic-children.md).

## Central question and sufficient foundations

Which identity, state and child specifications survive each kind of failure? EC-C03 supplies via registration, delayed cleanup and reuse; EC-C04 supplies dynamic ownership/removal/restart. Their shared C01 foundation supplies the real application lifecycle.

## Mechanism, baseline and controlled variation

Before-C05 design gate: this scenario's application root has exactly two permanent supervisor children, Registry then DynamicSupervisor, under :one_for_all. Registry uses keys: :unique, partitions: 1, name ElixirCore.C05.Registry. DynamicSupervisor is named ElixirCore.C05.Dynamic, internally :one_for_one, max_children=1, max_restarts=3/max_seconds=5. Both supervisor children have shutdown :infinity; the dynamic worker is permanent, type :worker, shutdown 1000, initialized 0, via key `"counter"`. No worker is started automatically by the root. The replay supplies its one dynamic specification explicitly.

OTP contract: :one_for_all reacts to a direct child's restart-worthy exit by terminating the other direct children then restarting the group in startup order. Failure of the nested worker is handled by its DynamicSupervisor; it does not itself trigger root sibling replacement. DynamicSupervisor initializes with an empty child map; a replacement instance does not recover prior dynamic specifications. A temporary application does not automatically restart its root after root failure.

Use a separate fresh application cycle for each matrix row. Monitor all relevant old PIDs before releasing the trigger. Every replacement requires an observer acknowledgement with that cycle's reference plus successful synchronous readiness calls before using a name.

| Case / precise changed factor | Old identities | Settled new state and availability evidence |
| --- | --- | --- |
| Baseline: explicit start, set 5, get via name | root/Registry/Dynamic/worker alive | get returns 5; dynamic active/specs=1 |
| Worker callback exits :ec_c05_failure | old worker DOWN; root/Registry/Dynamic survive | same dynamic spec starts new worker PID; readiness then via get=0; dynamic active/specs=1. Do not attempt to catch its brief outage. |
| `DynamicSupervisor.terminate_child(dynamic, worker)` | old worker DOWN; direct root children survive | :ok, settled dynamic specs/active=0, registry lookup eventually []; with no start requests this is deterministic unavailability. A separate monitored client call exits :noproc (match category, not full stack/call tuple). |
| `DynamicSupervisor.stop(dynamic, :ec_c05_subtree_failure, 1000)` | dynamic, old worker and old Registry all DOWN; root survives | root starts new Registry then new empty DynamicSupervisor; both PIDs differ, counts all 0 and lookup []; no worker is recreated. Known absent name gives deterministic :noproc. Explicitly submit one new spec, await readiness, then via get=0. |
| `Supervisor.stop(root, :ec_c05_root_failure, 1000)` | old root, Registry, Dynamic and worker all DOWN | temporary target application leaves started-app list; no root auto-restart. Explicit ensure_all_started creates a fresh empty root subtree. Only an explicit start_child restores the worker, whose state is 0. |

The subtree failure uses an orderly abnormal stop that executes DynamicSupervisor shutdown; it is not a brutal kill. This avoids claiming cleanup callbacks run on every exit. One-for-all is exercised at the direct-child level; registered dynamic worker failure, owner failure and root termination remain different events. Normal application stop in cleanup is a fourth lifecycle action, not a simulated worker crash.

Unavailable calls are tested only with the Registry alive and its key absent after spec deletion/subtree replacement. When the Registry itself is stopped, only assert process death/application state; do not assume the same :noproc shape for every invalid via path. Root/application termination reasons and incidental crash-log ordering are recorded descriptively, not exact golden tuples.

## Future layout and commands

Use `lab/lib/ec_c05.ex`, `lab/examples/ec_c05.exs`, `lab/test/ec_c05_test.exs`; add the :c05 branch to the extension root/application. Reuse extension concepts but no original source. Root selection is explicit via C01's :scenario key; do not change C01/C03/C04 topologies to fit C05. Keep one finite worker and one known key; no desired-child store or reconciler. Expected unavailable calls run in small monitored client processes, never in the application root or ExUnit process.

From the standalone repository root, after separate implementation authorization:

```sh
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=dev mix run --no-start examples/ec_c05.exs)
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=test mix test --no-start test/ec_c05_test.exs)
```

Use only the extension's dependency-free project/app `:elixir_core` and `ElixirCore` namespace. `--no-start` compiles/loads/configures but leaves the target stopped so the replay owns its lifecycle explicitly. These commands are proposals, not Stage B test results.

## Independent verification and cleanup

For every row inspect old/new root, Registry, Dynamic and worker identities, matching DOWN messages, root child membership, dynamic counts, Registry lookup and actual counter calls only when ready. Compare volatile 5 with reinitialized 0. For subtree/root loss, an empty new supervisor plus absence of any automatic start code proves lost specifications; a brief refute_receive alone does not. Observe application termination before explicit restart. Use deadline-based polling for Registry and application state, not sleeps to catch outages. At most one induced failure per fresh cycle keeps intensity limits from changing the experiment.

Always stop :elixir_core in after if this scenario started it and it still runs; await all known surviving subtree PIDs and scoped clients. Restore scenario/observer keys. Demonitor/flush only owned refs. If a bounded call fails, retain failure evidence and let the independent VM watchdog settle all owned processes; never kill a shared registry or call global cleanup. Supervisor shutdown :infinity is the OTP contract, not an unlimited test allowance.

All lifecycle tests are serial (`async: false`). Execute lifecycle matrices in fresh replay subprocesses; the focused ExUnit test checks their structured observations and exit status against independent expectations. Never arm a VM-halting watchdog in the shared ExUnit runner. A startup message alone can precede completed init; follow it with a successful bounded call/owner inspection. Match references/PIDs by identity, never literal rendering. Normal scenarios and focused tests exit 0; deliberate uncaught subprocess failures exit nonzero. Expected OTP crash reports are captured separately from deterministic result values.

Future process verification must enforce a finite VM-level deadline as well as local call/receive deadlines. Before starting the scenario, each replay arms a tiny independent watchdog process that calls `System.halt(124)` after 15 seconds unless explicitly disarmed after cleanup. The watchdog lives outside the target application tree and is monitored; an unexpected watchdog death fails the replay. Focused tests launch the replay in an owned OS subprocess via `Port`, capture its exit status, and verify normal cleanup plus disarming. Port.close alone is not proof that an OS child terminated. The watchdog bounds the process experiment even if Application.stop or a supervisor call blocks; forced halt is a failed cleanup outcome, never a passing demonstration. A small failure-path test must prove the watchdog terminates a deliberately held scenario without leaving its VM alive. Compilation occurs before the replay and is not covered by this scenario deadline. No generic launcher is requested. This is future verification design, not permission for Stage B process experiments.

## Ordinary alternative, scope ceiling and stop

Passing the PID directly avoids registration when ownership is local. Static supervision is sufficient for fixed children; persistent state and desired-child reconciliation require separate explicit designs. Ceiling: exactly two root children, one dynamic worker, four separate failure/removal cases and explicit recovery commands. No transient-outage timing assertion, uninterrupted availability, automatic reconciliation, persistence, services or distributed failover. Stop when identity/state/specification/availability outcomes for every row are independently established.

## Versioned evidence and remaining uncertainty

Target: Elixir 1.19.5 / OTP 28.3.2. Matching Elixir/Mix source and installed OTP application/supervisor source support these lifecycle predictions. Runtime execution and watchdog cleanup remain unverified until later implementation. No exact scheduler order, latency bound, PID, logging format, terminate-callback guarantee on kill or cross-version promise is asserted. Test deadlines are failure guards, not runtime service guarantees.

- [Supervisor strategies](https://elixir.hexdocs.pm/1.19.5/Supervisor.html#module-strategies)
- [DynamicSupervisor](https://elixir.hexdocs.pm/1.19.5/DynamicSupervisor.html)
- [Registry](https://elixir.hexdocs.pm/1.19.5/Registry.html#module-registrations)
- [Application](https://elixir.hexdocs.pm/1.19.5/Application.html)
- [OTP exact supervisor source](https://github.com/erlang/otp/blob/OTP-28.3.2/lib/stdlib/src/supervisor.erl)
- [OTP application master](https://github.com/erlang/otp/blob/OTP-28.3.2/lib/kernel/src/application_master.erl)

[Goal inventory](README.md) · [Extension entry](../README.md)
