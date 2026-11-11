# Run from lab: MIX_BUILD_PATH=../../runs/mix-build mix run examples/039-links.exs
# The runner is the outer unlinked observer; intentional failure stays inside
# the fixture. Map dot access selects a named field; ^ pins an existing value
# in a pattern, rather than rebinding it. try/after in with_pair ensures cleanup.

IO.puts("Baseline: spawn_link — abnormal child kills ordinary parent")

Lesson039.with_pair(:spawn_link, :child_failed, fn pair ->
  :ok = Lesson039.release(pair)
  :child_failed = Lesson039.down(pair.child, pair.child_ref)
  :child_failed = Lesson039.down(pair.parent, pair.parent_ref)
  false = Process.alive?(pair.child)
  false = Process.alive?(pair.parent)
  IO.inspect(:same_abnormal_reason)
end)

IO.puts("Baseline comparison: monitor-only parent receives DOWN and survives")

Lesson039.with_pair(:monitor, :child_failed, fn pair ->
  :ok = Lesson039.release(pair)
  :child_failed = Lesson039.down(pair.child, pair.child_ref)
  child = pair.child
  ref = pair.parent_child_ref

  {:DOWN, ^ref, :process, ^child, :child_failed} =
    Lesson039.message(pair.parent, pair.token, :event)

  true = is_reference(ref)
  true = ref != pair.child_ref
  :alive = Lesson039.ping(pair)
  IO.inspect(:parent_survived)
end)

IO.puts("Changed: normal linked child leaves ordinary parent alive")

Lesson039.with_pair(:spawn_link, :normal, fn pair ->
  :ok = Lesson039.release(pair)
  :normal = Lesson039.down(pair.child, pair.child_ref)
  child = pair.child
  ref = pair.parent_child_ref

  {:DOWN, ^ref, :process, ^child, :normal} =
    Lesson039.message(pair.parent, pair.token, :event)

  :alive = Lesson039.ping(pair)
  IO.inspect(:normal_did_not_propagate)
end)

IO.puts("Changed: Process.link + isolated trap_exit receives exact EXIT")

Lesson039.with_pair(:trap_link, :chosen_failure, fn pair ->
  :ok = Lesson039.release(pair)
  :chosen_failure = Lesson039.down(pair.child, pair.child_ref)
  child = pair.child
  {:EXIT, ^child, :chosen_failure} = Lesson039.message(pair.parent, pair.token, :event)
  :alive = Lesson039.ping(pair)
  send(pair.parent, {pair.token, :stop})
  :normal = Lesson039.down(pair.parent, pair.parent_ref)
  false = Lesson039.message(pair.parent, pair.token, :restored)
  IO.inspect(:exit_handled_flag_restored)
end)

# Handling EXIT is an explicit lifecycle decision, not successful/recovered work.
# Real applications normally choose higher-level lifecycle abstractions rather
# than hand-written process wiring. No restart or supervision is implemented here.
