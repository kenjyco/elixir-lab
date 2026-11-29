defmodule ElixirLab.CreditExperimentTest do
  use ExUnit.Case, async: true
  alias ElixirLab.CreditExperiment.Admission

  test "standard stream collects five correct results" do
    assert ElixirLab.CreditExperiment.baseline() == [ok: 1, ok: 4, ok: 9, ok: 16, ok: 25]
  end

  test "withheld completions pause production; one completion returns one credit" do
    owner = self()

    ElixirLab.CreditExperiment.with_cooperative(fn fixture ->
      watch(fixture, owner)
      paused = ElixirLab.CreditExperiment.status(fixture)
      assert paused.remaining == [3, 4, 5]
      assert paused.active == [1, 2]
      assert paused.credits == 0
      assert paused.counts.admitted == 2
      assert paused.counts.completed == 0
      assert paused.counts.in_flight == 2
      assert Admission.admit(fixture.boundary, 99) == :busy
      assert ElixirLab.CreditExperiment.status(fixture) == paused

      first = ElixirLab.CreditExperiment.complete_one(fixture)
      assert first.remaining == [4, 5]
      assert first.active == [2, 3]
      assert first.counts.admitted == 3
      assert first.counts.completed == 1
      assert first.counts.in_flight == 2

      final = Enum.reduce(1..4, first, fn _, _ -> ElixirLab.CreditExperiment.complete_one(fixture) end)
      assert final.remaining == []
      assert final.active == []
      assert final.credits == 2
      assert final.counts.admitted == 5
      assert final.counts.completed == 5
      assert final.counts.in_flight == 0
      assert final.counts.peak == 2
      assert final.counts.results == [{1, 1}, {2, 4}, {3, 9}, {4, 16}, {5, 25}]

      # Independently recount every measured transition, not just a peak field.
      {admitted, completed, peak} =
        Enum.reduce(final.counts.trace, {0, 0, 0}, fn {event, _n, measured}, {a, c, p} ->
          {a, c} = if event == :admit, do: {a + 1, c}, else: {a, c + 1}
          assert measured == a - c
          assert measured in 0..2
          {a, c, max(p, measured)}
        end)

      assert {admitted, completed, peak} == {5, 5, 2}
    end)

    assert_settled()
  end

  test "raw mailbox can exceed capacity even while both credits are occupied" do
    ElixirLab.CreditExperiment.with_cooperative(fn fixture ->
      watch(fixture, self())
      paused = ElixirLab.CreditExperiment.status(fixture)
      assert paused.counts.in_flight == 2
      assert ElixirLab.CreditExperiment.raw_probe(fixture) == %{queued: 6, drained: 6}
      after_probe = ElixirLab.CreditExperiment.status(fixture)
      assert after_probe.counts.admitted == 2
      assert after_probe.counts.completed == 0
      assert after_probe.counts.raw == 6
      assert after_probe.remaining == [3, 4, 5]
    end)

    assert_settled()
  end

  test "assertion failure settles producer and boundary with credits occupied" do
    assert_raise ExUnit.AssertionError, fn ->
      ElixirLab.CreditExperiment.with_cooperative(fn fixture ->
        watch(fixture, self())
        assert ElixirLab.CreditExperiment.status(fixture).credits == 0
        flunk("deliberate assertion failure")
      end)
    end

    assert_settled()
  end

  test "diagnostic resumes and drains even on assertion failure" do
    ElixirLab.CreditExperiment.with_cooperative(fn fixture ->
      watch(fixture, self())
      ElixirLab.CreditExperiment.status(fixture)

      assert_raise ExUnit.AssertionError, fn ->
        ElixirLab.CreditExperiment.raw_probe(fixture, fn count ->
          assert count == 6
          flunk("deliberate diagnostic assertion failure")
        end)
      end

      assert Admission.status(fixture.boundary).raw == 6
      assert ElixirLab.CreditExperiment.complete_one(fixture).counts.completed == 1
    end)

    assert_settled()
  end

  # Install independent monitors before cleanup; :normal receipts prove death,
  # not merely a reply or a late Process.alive? snapshot after PID loss.
  defp watch(fixture, owner) do
    witnesses =
      Enum.map([fixture.producer, fixture.boundary], fn pid ->
        {pid, Process.monitor(pid)}
      end)

    send(owner, {:witnesses, witnesses})
  end

  defp assert_settled do
    assert_receive {:witnesses, witnesses}, 1000

    Enum.each(witnesses, fn {pid, ref} ->
      assert_receive {:DOWN, ^ref, :process, ^pid, :normal}, 1000
      refute Process.alive?(pid)
    end)
  end
end
