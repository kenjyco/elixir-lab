defmodule Lesson028Test do
  use ExUnit.Case

  test "ASCII has one byte and codepoint per grapheme" do
    assert Lesson028.counts("cat") == {3, 3, 3}
    assert String.codepoints("cat") == ["c", "a", "t"]
    assert String.graphemes("cat") == ["c", "a", "t"]
    assert String.to_charlist("cat") == [99, 97, 116]
    assert ~c"cat" == [99, 97, 116]
  end

  test "precomposed accent is one codepoint encoded in two bytes" do
    text = "é"
    assert String.valid?(text)
    assert text == <<195, 169>>
    assert Lesson028.counts(text) == {2, 1, 1}
    assert String.codepoints(text) == [<<195, 169>>]
    assert String.graphemes(text) == [text]
    assert String.to_charlist(text) == [233]
    assert ~c"é" == [233]
    # refute/1 requires false or nil; here the two lists must not be equal.
    refute String.to_charlist(text) == [195, 169]
  end

  test "escaped combining fixture retains its exact bytes and codepoint sequence" do
    text = "e\u0301"
    assert String.valid?(text)
    # These assertions catch accidental replacement by precomposed é.
    assert text == <<101, 204, 129>>
    refute text == "é"
    assert Lesson028.counts(text) == {3, 2, 1}
    assert String.codepoints(text) == [<<101>>, <<204, 129>>]
    assert String.codepoints(text) == ["e", "\u0301"]
    assert String.graphemes(text) == [text]
    assert String.to_charlist(text) == [101, 769]
    assert ~c"e\u0301" == [101, 769]
    refute String.to_charlist(text) == [101, 204, 129]
  end

  test "empty valid text has zero counts and empty decompositions" do
    assert String.valid?("")
    assert Lesson028.counts("") == {0, 0, 0}
    assert String.codepoints("") == []
    assert String.graphemes("") == []
    assert String.to_charlist("") == []
  end

  test "a one-byte binary need not be valid UTF-8 text" do
    invalid = <<255>>
    assert is_binary(invalid)
    assert byte_size(invalid) == 1
    assert String.valid?(invalid) == false
    # Outside counts/1's supported domain; no claim that String APIs all raise.
  end
end
