defmodule Lesson039Test do
  use ExUnit.Case, async: true

  test "outer observer sees same abnormal reason in linked child and parent" do
    Lesson039.with_pair(:spawn_link, {:failed, 39}, fn pair ->
      refute pair.parent == self()
      refute pair.child == pair.parent
      {:links, links} = Process.info(self(), :links)
      refute pair.parent in links
      refute pair.child in links
      assert :ok == Lesson039.release(pair)
      assert {:failed, 39} == Lesson039.down(pair.child, pair.child_ref)
      assert {:failed, 39} == Lesson039.down(pair.parent, pair.parent_ref)
      refute Process.alive?(pair.child)
      refute Process.alive?(pair.parent)
    end)
  end

  test "monitor-only parent reports the exact DOWN and handles a later request" do
    Lesson039.with_pair(:monitor, :failed, fn pair ->
      {:links, links} = Process.info(pair.parent, :links)
      refute pair.child in links
      assert :ok == Lesson039.release(pair)
      assert :failed == Lesson039.down(pair.child, pair.child_ref)

      assert {:DOWN, pair.parent_child_ref, :process, pair.child, :failed} ==
               Lesson039.message(pair.parent, pair.token, :event)

      refute pair.parent_child_ref == pair.child_ref
      assert :alive == Lesson039.ping(pair)
      refute Process.alive?(pair.child)
    end)
  end

  test "normal exit leaves an ordinary spawn_link parent alive" do
    Lesson039.with_pair(:spawn_link, :normal, fn pair ->
      {:trap_exit, false} = Process.info(pair.parent, :trap_exit)
      {:links, parent_links} = Process.info(pair.parent, :links)
      {:links, child_links} = Process.info(pair.child, :links)
      assert pair.child in parent_links
      assert pair.parent in child_links
      assert :ok == Lesson039.release(pair)
      assert :normal == Lesson039.down(pair.child, pair.child_ref)

      assert {:DOWN, pair.parent_child_ref, :process, pair.child, :normal} ==
               Lesson039.message(pair.parent, pair.token, :event)

      assert :alive == Lesson039.ping(pair)
    end)
  end

  test "explicit Process.link is bidirectional; isolated trap receives EXIT and restores flag" do
    Lesson039.with_pair(:trap_link, {:chosen, :failure}, fn pair ->
      {:trap_exit, true} = Process.info(pair.parent, :trap_exit)
      {:links, parent_links} = Process.info(pair.parent, :links)
      {:links, child_links} = Process.info(pair.child, :links)
      assert pair.child in parent_links
      assert pair.parent in child_links
      assert :ok == Lesson039.release(pair)
      assert {:chosen, :failure} == Lesson039.down(pair.child, pair.child_ref)

      assert {:EXIT, pair.child, {:chosen, :failure}} ==
               Lesson039.message(pair.parent, pair.token, :event)

      assert :alive == Lesson039.ping(pair)
      send(pair.parent, {pair.token, :stop})
      assert :normal == Lesson039.down(pair.parent, pair.parent_ref)
      assert false == Lesson039.message(pair.parent, pair.token, :restored)
      refute Process.alive?(pair.parent)
    end)
  end

  test "assertion failure before release still stops both processes normally" do
    owner = self()
    receipt = make_ref()

    runner_flag = Process.info(self(), :trap_exit)

    # for binds each mode in turn and evaluates the body for this finite list.
    for mode <- [:spawn_link, :monitor, :trap_link] do
      assert_raise ExUnit.AssertionError, fn ->
        Lesson039.with_pair(mode, :not_released, fn pair ->
          parent_witness = Process.monitor(pair.parent)
          child_witness = Process.monitor(pair.child)
          send(owner, {receipt, pair.parent, pair.child, parent_witness, child_witness})
          flunk("deliberate callback assertion")
        end)
      end

      assert_receive {^receipt, parent, child, parent_witness, child_witness}
      assert :normal == Lesson039.down(parent, parent_witness)
      assert :normal == Lesson039.down(child, child_witness)
      refute Process.alive?(parent)
      refute Process.alive?(child)
    end

    assert runner_flag == Process.info(self(), :trap_exit)
  end
end
