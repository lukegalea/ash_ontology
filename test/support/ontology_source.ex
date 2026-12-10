# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.Test.Source do
  @moduledoc """
  The generator's test source: the fixture resources inventoried, the real
  semantic manifest of this build, two host-declared backing kinds, and one
  pack under the fixture packs dir.
  """

  @behaviour AshOntology.Source

  @impl true
  def otp_app, do: :ash_ontology

  @impl true
  def resources do
    [
      AshOntology.Test.Facade.WorkItem,
      AshOntology.Test.Strangler.User,
      AshOntology.Test.Plain.Thing,
      AshOntology.Test.Host.Projection,
      AshOntology.Test.Host.Fold
    ]
  end

  @impl true
  def manifest, do: AshAgentTools.semantic_manifest(:ash_ontology)

  @impl true
  def backing(AshOntology.Test.Host.Projection) do
    {:host, "projected",
     [
       %{
         "kind" => "projected",
         "resource" => "AshOntology.Test.Host.SourceRecord",
         "relation" => %{
           "repo" => "AshOntology.Test.Repo",
           "schema" => "public",
           "table" => "source_records"
         }
       }
     ]}
  end

  def backing(AshOntology.Test.Host.Fold) do
    {:host, "folded",
     [
       %{
         "kind" => "folded",
         "resource" => "AshOntology.Test.Host.AttributeAssertion",
         "relation" => nil,
         "attributes" => ["email", "name"]
       }
     ]}
  end

  def backing(_resource), do: nil

  @impl true
  def packs_dir, do: "test/support/fixtures/packs"

  @impl true
  def sections do
    %{"AshOntology.Test.Extra.extra" => "not projected: the test source's own row"}
  end
end
