# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.ModelMapTest do
  @moduledoc """
  The model map, against a committed fixture overlay: the overlay read as rows,
  the hop chains walked to their sources, the strangled estate, the diagram,
  and the reader's paths and format refusal.

  Everything here reads declarations: the fixture overlay and `ash_strangler`'s
  model of the mapping. No database is touched and no actor is built, because
  the page itself reads no row and needs no tenant.
  """

  use ExUnit.Case, async: false

  alias AshOntology.{Domain, Overlay, Type}

  @fixture Path.expand("../support/fixtures/ontology.json", __DIR__)

  # Every test pins the reader's first path itself, so no test's order or
  # environment manipulation can leave another reading the wrong file.
  setup do
    Application.put_env(:ash_ontology, :overlay_path, @fixture)
    on_exit(fn -> Application.delete_env(:ash_ontology, :overlay_path) end)
    :ok
  end

  # -- the overlay, as rows ---------------------------------------------------

  test "the overlay names the strangled entry at its phase, over the legacy relation" do
    entry = Overlay.entry("AshOntology.Test.Strangler.User")

    assert entry.kind == "strangled"
    assert entry.phase == "read_from_legacy"

    assert entry.relation == %{
             "repo" => "AshOntology.Test.Repo",
             "schema" => "strangler",
             "table" => "users"
           }

    # The hop chain walks down to the legacy relation the view is over.
    assert [%{"kind" => "strangled", "source" => "AshOntology.Test.Legacy.UserTwin"}] =
             entry.hops
  end

  test "every overlay entry is a table row, with its facet and its chain" do
    entries = Overlay.resources()
    rows = Type.rows()

    assert length(rows) == length(entries)

    assert %Type{} = row = Enum.find(rows, &(&1.module == "AshOntology.Test.Strangler.User"))
    assert row.id == "AshOntology.Test.Strangler.User"
    assert row.kind == "strangled"
    assert row.phase == ":read_from_legacy"
    assert row.rows_from =~ "strangler.users"
    assert row.hops =~ "AshOntology.Test.Legacy.UserTwin"
    assert row.hops =~ "legacy.users"
    assert row.actions == length(Overlay.entry("AshOntology.Test.Strangler.User").actions)
    assert row.relationship_count == 1
  end

  test "a facade's chain walks down to its source's own rows" do
    row = Enum.find(Type.rows(), &(&1.module == "AshOntology.Test.Facade.WorkItem"))

    assert row.kind == "facade"
    assert row.hops =~ "AshOntology.Test.Strangler.User"
    assert row.hops =~ "strangled"
    assert row.hops =~ "legacy.users"
  end

  test "an owned entry carries no chain and no relation" do
    entry = Overlay.entry("AshOntology.Test.Plain.Thing")

    assert entry.kind == "owned"
    assert entry.hops == []
    assert entry.relation == nil
  end

  # -- the reports ------------------------------------------------------------

  test "the actions report carries effects and the lineage edges" do
    {:ok, rows} = run_actions(nil)

    assert length(rows) == length(Enum.flat_map(Overlay.resources(), & &1.actions))

    # A declared effect and the pack edges the fixture carries.
    assert row =
             Enum.find(
               rows,
               &(&1.resource == "AshOntology.Test.Plain.Thing" and &1.action == "open")
             )

    assert row.effects =~ "attribute_write name"
    assert row.consequence == "mutation"
    assert row.edges =~ "bpmn: triage"
    assert row.edges =~ "recipes: triage.opened"
  end

  test "the actions report narrows by a partial module name" do
    {:ok, rows} = run_actions("Strangler")

    assert rows != []
    assert Enum.all?(rows, &(&1.resource == "AshOntology.Test.Strangler.User"))
  end

  test "the hops report names every hop, in order, façades included" do
    {:ok, rows} = AshOntology.Domain.hop_rows()

    assert %{resource: "AshOntology.Test.Facade.WorkItem"} =
             Enum.find(rows, &(&1.source == "AshOntology.Test.Strangler.User"))

    assert not is_nil(
             Enum.find(
               rows,
               &(&1.resource == "AshOntology.Test.Strangler.User" and &1.kind == "strangled")
             )
           )

    assert Enum.any?(rows, &(&1.relation =~ "legacy.users"))
  end

  test "the estate report shows coverage and the relation's columns" do
    rows = AshOntology.Domain.estate_rows!(nil)

    assert %{maps_to: coverage} =
             Enum.find(
               rows,
               &(&1.resource == "AshOntology.Test.Strangler.User" and &1.column == "")
             )

    assert coverage =~ ~r/^\d+ of \d+ legacy columns mapped$/

    columns =
      rows
      |> Enum.filter(&(&1.resource == "AshOntology.Test.Strangler.User" and &1.column != ""))

    # Every column of the relation is accounted: mapped (with the lens's
    # combinator), declared unmapped, or honestly not mapped — never absent.
    assert Enum.all?(columns, &is_binary(&1.maps_to))
    assert Enum.any?(columns, &(&1.maps_to == "declared unmapped"))
  end

  test "the code interfaces read the same rows as the domain" do
    fields = fn records ->
      records
      |> Enum.sort_by(& &1.id)
      |> Enum.map(fn row ->
        row
        |> Map.take([
          :id,
          :module,
          :domain,
          :kind,
          :phase,
          :hops,
          :rows_from,
          :actions,
          :relationship_count
        ])
      end)
    end

    assert fields.(Domain.list_types!()) == fields.(AshOntology.Type.rows())
    assert Enum.any?(Domain.action_rows!("Thing"), &(&1.action == "open"))
  end

  # -- the diagram ------------------------------------------------------------

  test "the diagram draws the chains and mermaid-safe labels" do
    {:ok, %{source: mermaid, markers: []}} = AshOntology.Diagram.diagram(%{contexts: %{}})

    assert mermaid =~ "flowchart LR"
    assert mermaid =~ "AshOntology_Test_Facade_WorkItem"
    assert mermaid =~ "AshOntology_Test_Strangler_User"
    assert mermaid =~ "facade"
    refute mermaid =~ "#"

    # An owned type draws nothing.
    refute mermaid =~ "AshOntology_Test_Plain_Thing"
  end

  # -- the reader's paths and format -----------------------------------------

  test "the configured overlay path comes first, then priv, then docs" do
    try do
      Application.put_env(:ash_ontology, :overlay_path, "somewhere/else.json")
      assert hd(Overlay.paths()) == "somewhere/else.json"
    after
      Application.put_env(:ash_ontology, :overlay_path, @fixture)
    end

    assert List.last(Overlay.paths()) == Path.join(File.cwd!(), "docs/ontology.json")
  end

  test "the reader refuses a file that is not the format it writes" do
    path =
      Path.join(
        System.tmp_dir!(),
        "ontology-wrong-format-#{System.unique_integer([:positive])}.json"
      )

    File.write!(path, Jason.encode!(%{"format" => "someone.else/1"}))

    try do
      assert_raise ArgumentError, ~r/mix ash_ontology.overlay/, fn -> Overlay.read(path) end
    after
      File.rm(path)
    end
  end

  test "the reader names the regenerate command when the file is missing" do
    path =
      Path.join(System.tmp_dir!(), "ontology-missing-#{System.unique_integer([:positive])}.json")

    assert {:error, reason} = Overlay.read(path)
    assert reason =~ "mix ash_ontology.overlay"
  end

  test "the fixture reads back as the format the package writes" do
    assert {:ok, %{"format" => format}} = Overlay.read(@fixture)
    assert format == AshOntology.Document.format()
  end

  # -- helpers ----------------------------------------------------------------

  defp run_actions(filter) do
    input = Ash.ActionInput.for_action(AshOntology.Type, :actions, %{})

    input = if filter, do: Ash.ActionInput.set_argument(input, :resource, filter), else: input

    Ash.run_action(input)
  end
end
