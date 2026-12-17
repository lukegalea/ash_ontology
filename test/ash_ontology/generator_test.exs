# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.GeneratorTest do
  @moduledoc """
  The generated overlay, built from the test source: byte stability, the
  manifest digest, the absence of deployment configuration, the backing kinds
  in precedence, hop shapes, and the action edges.
  """
  use ExUnit.Case, async: true

  alias Ash.Resource.Info
  alias AshOntology.{Document, Generator}
  alias AshOntology.Test.Source

  describe "determinism" do
    test "two builds of the same code render the same bytes" do
      assert Document.encode(Generator.build(Source)) == Document.encode(Generator.build(Source))
    end

    test "the digest is the sha256 of the canonical body without the digest key" do
      document = Generator.build(Source)

      assert document["digest"] == Document.digest(Map.delete(document, "digest"))
      assert String.starts_with?(document["digest"], "sha256:")
      assert document["manifest_digest"] =~ ~r/^sha256:[0-9a-f]{64}$/
    end

    test "the recorded manifest digest covers exactly the inventoried symbols" do
      manifest = Source.manifest()
      inventoried = MapSet.new(Source.resources(), &inspect/1)

      symbols =
        Enum.filter(manifest["symbols"], fn symbol ->
          MapSet.member?(inventoried, manifest_module(symbol))
        end)

      digest =
        manifest
        |> Map.delete("hashes")
        |> Map.put("symbols", symbols)
        |> Document.digest()

      assert Generator.build(Source)["manifest_digest"] == digest
    end

    test "the document is the format the package writes, sorted by module" do
      document = Generator.build(Source)

      assert document["format"] == "ash_ontology/1"
      assert document["resources"] == Enum.sort_by(document["resources"], & &1["module"])
      assert document["generator"]["name"] == "ash_ontology"
      assert document["generator"]["version"] != nil
    end
  end

  describe "deployment configuration" do
    test "no entry carries a host, port, database or dataset key" do
      document = Generator.build(Source)

      forbidden = ~w(host hostname port database dataset)

      for path <- paths(document), List.last(path) in forbidden do
        flunk("the overlay carries #{inspect(List.last(path))} at #{Enum.join(path, ".")}")
      end

      flat = inspect(document)
      refute flat =~ "5432"
      refute flat =~ "postgres://"
    end
  end

  describe "backing facets" do
    test "every inventoried resource has an entry, and the names are the module names" do
      document = Generator.build(Source)
      names = Enum.map(document["resources"], & &1["module"])

      assert names == Enum.sort(names)

      for resource <- Source.resources() do
        assert inspect(resource) in names
      end
    end

    test "the kinds come in the precedence, each from a declaration" do
      document = Generator.build(Source)

      assert entry(document, "AshOntology.Test.Facade.WorkItem")["kind"] == "facade"
      assert entry(document, "AshOntology.Test.Strangler.User")["kind"] == "strangled"
      assert entry(document, "AshOntology.Test.Host.Projection")["kind"] == "projected"
      assert entry(document, "AshOntology.Test.Host.Fold")["kind"] == "folded"
      assert entry(document, "AshOntology.Test.Plain.Thing")["kind"] == "owned"

      # The union and derived kinds are read straight off ash_strangler's
      # declarations; the two fixture declarations carry them.
      assert Generator.kind(Source, AshOntology.Test.Union.Visits) == "union"
      assert Generator.kind(Source, AshOntology.Test.Derived.View) == "derived"
    end

    test "a strangled facet carries its declared phase; an owned one none" do
      document = Generator.build(Source)

      assert entry(document, "AshOntology.Test.Strangler.User")["phase"] == "read_from_legacy"
      assert entry(document, "AshOntology.Test.Plain.Thing")["phase"] == nil
    end

    test "a strangled facet's hop names the relation its declaration gives, and no dataset" do
      document = Generator.build(Source)
      entry = entry(document, "AshOntology.Test.Strangler.User")

      assert [hop] = entry["hops"]
      assert hop["kind"] == "strangled"
      assert hop["source"] == "AshOntology.Test.Legacy.UserTwin"

      assert hop["relation"] == %{
               "repo" => "AshOntology.Test.Repo",
               "schema" => "legacy",
               "table" => "users"
             }

      refute Map.has_key?(hop, "dataset")
      refute Map.has_key?(hop, "edges")
      refute Map.has_key?(hop, "mapping_version")

      # The resource's own relation is the view it is, not the legacy table.
      assert entry["relation"] == %{
               "repo" => "AshOntology.Test.Repo",
               "schema" => "strangler",
               "table" => "users"
             }
    end

    test "a facade carries no storage and its chain names the row source" do
      document = Generator.build(Source)
      entry = entry(document, "AshOntology.Test.Facade.WorkItem")

      assert entry["relation"] == nil

      assert [facade_hop, strangled_hop] = entry["hops"]
      assert facade_hop["kind"] == "facade"
      assert facade_hop["relation"] == nil
      assert strangled_hop["kind"] == "strangled"
      assert strangled_hop["source"] == "AshOntology.Test.Legacy.UserTwin"
    end

    test "a host-declared facet passes its backing hops through, nil fields dropped" do
      document = Generator.build(Source)

      assert [
               %{
                 "kind" => "projected",
                 "resource" => "AshOntology.Test.Host.SourceRecord",
                 "relation" => %{"table" => "source_records"}
               }
             ] =
               entry(document, "AshOntology.Test.Host.Projection")["hops"]

      assert [
               %{
                 "kind" => "folded",
                 "resource" => "AshOntology.Test.Host.AttributeAssertion",
                 "attributes" => attributes
               }
             ] =
               entry(document, "AshOntology.Test.Host.Fold")["hops"]

      assert attributes == ["email", "name"]
      refute Map.has_key?(hd(entry(document, "AshOntology.Test.Host.Fold")["hops"]), "relation")
    end

    test "an owned facet's hop chain is empty" do
      assert entry(Generator.build(Source), "AshOntology.Test.Plain.Thing")["hops"] == []
    end

    test "the relation parts helper answers for Postgres-backed modules only" do
      assert Generator.relation_parts(AshOntology.Test.Legacy.UserTwin) == %{
               "repo" => "AshOntology.Test.Repo",
               "schema" => "legacy",
               "table" => "users"
             }

      assert Generator.relation_parts(AshOntology.Test.Plain.Thing) == nil
    end
  end

  describe "action edges" do
    test "an action's effects carry its declared writes" do
      document = Generator.build(Source)

      open = action_entry(document, "AshOntology.Test.Plain.Thing", "open")

      assert %{"op" => "attribute_write", "target" => "name"} in open["effects"]

      assert Enum.all?(Enum.flat_map(document["resources"], & &1["actions"]), fn action ->
               effects = Map.get(action, "effects", [])
               Enum.all?(effects, &(is_map_key(&1, "op") and is_map_key(&1, "target")))
             end)
    end

    test "an action's consequence follows its type when no declaration decides" do
      document = Generator.build(Source)

      read = action_entry(document, "AshOntology.Test.Plain.Thing", "read")
      assert read["consequence"] == "read"

      destroy = action_entry(document, "AshOntology.Test.Strangler.User", "destroy")
      assert destroy["consequence"] == "destructive"
    end

    test "an action with no edges adds no edge keys" do
      read = action_entry(Generator.build(Source), "AshOntology.Test.Plain.Thing", "read")

      refute Map.has_key?(read, "effects")
      refute Map.has_key?(read, "bpmn")
      refute Map.has_key?(read, "recipes")
      refute Map.has_key?(read, "emits")
      refute Map.has_key?(read, "listens")
    end

    test "BPMN and recipe edges come from the source's packs dir" do
      document = Generator.build(Source)
      open = action_entry(document, "AshOntology.Test.Plain.Thing", "open")

      assert open["bpmn"] == ["triage"]
      assert open["recipes"] == ["triage.opened"]
    end

    test "signal and listener edges come from the emit and signals_in declarations" do
      actions = Generator.actions(Source, AshOntology.Test.Signals.Widget)

      create = Enum.find(actions, &(&1["name"] == "create_with_signal"))
      assert create["emits"] == ["AshOntology.Test.Signals.widget_created"]

      handle = Enum.find(actions, &(&1["name"] == "handle_widget_created"))
      assert handle["listens"] == ["AshOntology.Test.Signals.widget_created"]

      refute Map.has_key?(create, "listens")
      refute Map.has_key?(handle, "emits")
    end

    test "actions are read from the resource's own declarations and sorted" do
      document = Generator.build(Source)
      entry = entry(document, "AshOntology.Test.Strangler.User")
      actions = entry["actions"]

      assert actions == Enum.sort_by(actions, &{&1["name"], &1["action_type"]})
      assert Enum.any?(actions, &(&1["action_type"] == "read" and &1["primary"]))
      assert Enum.all?(actions, &Map.has_key?(&1, "name"))
    end
  end

  describe "relationships" do
    test "relationships are read from the manifest" do
      document = Generator.build(Source)

      entry = entry(document, "AshOntology.Test.Host.Projection")

      assert Enum.all?(entry["relationships"], fn relationship ->
               Map.has_key?(relationship, "name") and Map.has_key?(relationship, "type") and
                 Map.has_key?(relationship, "destination")
             end)
    end
  end

  describe "section coverage" do
    test "every Spark section the inventoried resources use has a mapping" do
      section_map = Generator.section_map(Source)
      used = Enum.flat_map(Source.resources(), &sections_of/1) |> Enum.uniq()

      assert used != []

      for section <- used do
        assert Map.has_key?(section_map, section),
               "no mapping for Spark section #{section}: the overlay would silently ignore it"
      end
    end

    test "the source's own rows merge under the package's map" do
      section_map = Generator.section_map(Source)

      assert section_map["AshOntology.Test.Extra.extra"] ==
               "not projected: the test source's own row"

      assert section_map["Ash.Resource.Dsl.actions"] ==
               "actions, with effects, posture, consequence and edges"

      assert Map.has_key?(section_map, "AshStrangler.Resource.strangler")
    end
  end

  defp entry(document, module), do: Enum.find(document["resources"], &(&1["module"] == module))

  defp action_entry(document, module, name) do
    document
    |> entry(module)
    |> Map.fetch!("actions")
    |> Enum.find(&(&1["name"] == name))
  end

  defp paths(value, prefix \\ [])
  defp paths(%{} = map, prefix), do: Enum.flat_map(map, fn {k, v} -> paths(v, prefix ++ [k]) end)
  defp paths(list, prefix) when is_list(list), do: Enum.flat_map(list, &paths(&1, prefix))
  defp paths(_value, prefix), do: [prefix]

  defp manifest_module(%{"kind" => "resource", "module" => module}), do: module

  defp manifest_module(%{"id" => id}) do
    id |> String.split("#", parts: 2) |> hd() |> String.replace_prefix("ash:v0:", "")
  end

  defp sections_of(resource) do
    [Ash.Resource.Dsl | Info.extensions(resource)]
    |> Enum.flat_map(fn extension ->
      extension.sections()
      |> List.wrap()
      |> Enum.map(fn section -> inspect(extension) <> "." <> Atom.to_string(section.name) end)
    end)
  end
end
