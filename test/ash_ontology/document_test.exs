# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.DocumentTest do
  @moduledoc "The format and its writer: key order, canonical form, digest, drift."
  use ExUnit.Case, async: true

  alias AshOntology.Document

  describe "encode/2" do
    test "ranks the overlay's key order first and sorts the rest" do
      document = %{"digest" => "d", "format" => Document.format(), "zebra" => 1, "alpha" => 2}
      encoded = Document.encode(document)

      assert encoded =~ ~s("format": "ash_ontology/1")

      # The ranked keys come before the sorted remainder.
      format_index = String.split(encoded, "\n") |> Enum.find_index(&(&1 =~ ~s("format")))
      digest_index = String.split(encoded, "\n") |> Enum.find_index(&(&1 =~ ~s("digest")))
      alpha_index = String.split(encoded, "\n") |> Enum.find_index(&(&1 =~ ~s("alpha")))
      zebra_index = String.split(encoded, "\n") |> Enum.find_index(&(&1 =~ ~s("zebra")))

      assert format_index < digest_index
      assert alpha_index < zebra_index
      assert encoded =~ ~s("alpha": 2)
    end

    test "appends exactly one trailing newline" do
      encoded = Document.encode(%{"format" => Document.format()})
      assert String.ends_with?(encoded, "\n") and not String.ends_with?(encoded, "\n\n")
    end
  end

  describe "canonical/1 and digest/1" do
    test "canonical sorts keys at every depth and drops whitespace" do
      canonical = Document.canonical(%{"b" => %{"z" => 1, "a" => 2}, "a" => [3, 1]})

      assert canonical == ~s({"a":[3,1],"b":{"a":2,"z":1}})
    end

    test "the digest is sha256 over the canonical form" do
      document = %{"format" => Document.format()}

      expected =
        :crypto.hash(:sha256, Document.canonical(document)) |> Base.encode16(case: :lower)

      assert Document.digest(document) == "sha256:" <> expected
    end
  end

  describe "drift_report/2" do
    test "names the first differing paths and the two digests" do
      committed = Jason.encode!(%{"digest" => "sha256:a", "resources" => []})
      built = Jason.encode!(%{"digest" => "sha256:b", "resources" => []})

      report = IO.iodata_to_binary(Document.drift_report(committed, built))

      assert report =~ "The first differences, by path:"
      assert report =~ "~ digest: committed \"sha256:a\", would write \"sha256:b\""
      assert report =~ "Recorded digest sha256:a, would write sha256:b."
    end

    test "says a key was added or removed" do
      committed = Jason.encode!(%{"digest" => "d"})
      built = Jason.encode!(%{"digest" => "d", "resources" => [%{"module" => "M"}]})

      report = IO.iodata_to_binary(Document.drift_report(committed, built))

      assert report =~ "+ resources (only in what would be written)"
    end

    test "empty when the two sides are not comparable JSON documents" do
      assert Document.drift_report(nil, "not json") == ""
      assert Document.drift_report("[]", "{}") == ""
    end
  end
end
